import { readFileSync } from "fs";
import { join, dirname } from "path";
import { fileURLToPath } from "url";

const __dirname = dirname(fileURLToPath(import.meta.url));
const PROJECT_DIR = join(__dirname, "..");

// Load Prisma schema & parse
const prismaRaw = readFileSync(
  join(PROJECT_DIR, "..", "servicebook-admin", "prisma", "schema.prisma"),
  "utf-8"
);

// Parse like the diff script
let cleaned = prismaRaw.replace(/\/\/.*$/gm, "").replace(/\/\*[\s\S]*?\*\//g, "");
const lines = cleaned.split("\n");

let currentModel = null;
let currentBlock = null;
const models = {};

for (const line of lines) {
  const trimmed = line.trim();
  if (!trimmed || trimmed.startsWith("generator") || trimmed.startsWith("datasource")) continue;

  const modelMatch = trimmed.match(/^model\s+(\w+)\s*\{$/);
  if (modelMatch) {
    currentModel = { name: modelMatch[1], fields: [], tableName: null };
    currentBlock = "model";
    continue;
  }

  if (trimmed.match(/^enum\s+\w+\s*\{$/)) { currentBlock = "enum"; continue; }
  if (trimmed === "}") {
    if (currentModel && currentBlock === "model") models[currentModel.name] = currentModel;
    currentModel = null; currentBlock = null; continue;
  }
  if (!currentModel || currentBlock !== "model") continue;

  const mapMatch = trimmed.match(/^@@map\("(.+)"\)$/);
  if (mapMatch) { currentModel.tableName = mapMatch[1]; continue; }
  if (trimmed.startsWith("@@")) continue;

  const fieldMatch = trimmed.match(/^(\w+)\s+(\S+?)(\s*@.+)?$/);
  if (!fieldMatch) continue;

  let fieldName = fieldMatch[1];
  let fieldType = fieldMatch[2];
  const attrs = fieldMatch[3] || "";

  // Skip relation fields
  if (/^[A-Z]/.test(fieldType) && !fieldType.includes("@db.") && !["String","Int","Float","Boolean","DateTime","Decimal","Json","BigInt"].includes(fieldType)) continue;

  currentModel.fields.push({ name: fieldName, type: fieldType, attrs });
}

// Load live schema
const meta = JSON.parse(readFileSync(join(PROJECT_DIR, "db-export", "schema-meta.json"), "utf-8"));

// Check Product model fields
const prodModel = models["Product"];
console.log("Prisma Product field names:");
const fnames = prodModel.fields.map(f => f.name);
console.log(fnames.join(", "));
console.log("\nHas category_id:", fnames.includes("category_id"));

// Build reverse map: tableName -> model
const tableToModel = {};
for (const [mn, m] of Object.entries(models)) {
  tableToModel[m.tableName || mn.toLowerCase()] = mn;
}
console.log("\ntableToModel['products']:", tableToModel["products"]);

// Now check the actual column matching
const tname = "products";
const modelName = tableToModel[tname];
const prismaModel = models[modelName];

const prismaCols = {};
for (const f of prismaModel.fields) prismaCols[f.name] = f;

const liveCols = {};
for (const c of meta.tables[tname].columns) liveCols[c.name] = c;

console.log("\nLive columns:", Object.keys(liveCols).join(", "));
console.log("\nPrisma columns:", Object.keys(prismaCols).join(", "));

console.log("\n--- Missing from Prisma ---");
for (const cname of Object.keys(liveCols)) {
  if (!prismaCols[cname]) console.log(`  ${cname} missing from Prisma`);
}

console.log("\n--- Extra in Prisma ---");
for (const cname of Object.keys(prismaCols)) {
  if (!liveCols[cname]) console.log(`  ${cname} extra in Prisma`);
}
