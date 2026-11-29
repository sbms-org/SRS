import { readFileSync } from "fs";

const raw = readFileSync(
  new URL("../../servicebook-admin/prisma/schema.prisma", import.meta.url),
  "utf-8"
);

let cleaned = raw.replace(/\/\/.*$/gm, "").replace(/\/\*[\s\S]*?\*\//g, "");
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

  const enumMatch = trimmed.match(/^enum\s+(\w+)\s*\{$/);
  if (enumMatch) { currentBlock = "enum"; continue; }

  if (trimmed === "}") {
    if (currentModel && currentBlock === "model") {
      models[currentModel.name] = currentModel;
    }
    currentModel = null;
    currentBlock = null;
    continue;
  }

  if (!currentModel || currentBlock !== "model") continue;

  const mapMatch = trimmed.match(/^@@map\("(.+)"\)$/);
  if (mapMatch) { currentModel.tableName = mapMatch[1]; continue; }
  if (trimmed.startsWith("@@")) continue;

  const fieldMatch = trimmed.match(/^(\w+)\s+(\S+?)(\s*@.+)?$/);
  if (fieldMatch) {
    currentModel.fields.push({
      name: fieldMatch[1],
      type: fieldMatch[2],
      attrs: fieldMatch[3] || "",
    });
  }
}

const prod = models["Product"];
console.log("Product fields:", prod.fields.map((f) => f.name).join(", "));
console.log("Has category_id:", prod.fields.some((f) => f.name === "category_id"));
console.log("Table name:", prod.tableName);
console.log("Total Product fields:", prod.fields.length);

console.log("\n--- Checking specific fields ---");
for (const f of prod.fields) {
  if (f.name.includes("category") || f.name.includes("brand")) {
    console.log(`  ${f.name}: type=${f.type}, attrs=${f.attrs}`);
  }
}

const addr = models["Address"];
console.log("\nAddress fields:", addr ? addr.fields.map((f) => f.name).join(", ") : "NOT FOUND");

const order = models["Order"];
console.log("\nOrder fields:", order ? order.fields.map((f) => f.name).join(", ") : "NOT FOUND");

// Check if tableToModel mapping is correct
console.log("\n--- Table mapping ---");
for (const [k, v] of Object.entries(models)) {
  console.log(`  ${k} -> @map("${v.tableName || k.toLowerCase()}")`);
}
