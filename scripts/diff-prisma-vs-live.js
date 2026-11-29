#!/usr/bin/env node
// =============================================================================
// ServiceBook — Diff Live DB Schema vs Prisma Schema
// =============================================================================
// Compares the live Supabase database schema (from schema-meta.json) against
// the Prisma schema in servicebook-admin/prisma/schema.prisma.
//
// Outputs:
//   1. Missing tables (in DB but not in Prisma, or vice versa)
//   2. Missing columns per table
//   3. Type/nullable/default mismatches
//   4. Summary of changes needed
//
// Usage:
//   node scripts/diff-prisma-vs-live.js
// =============================================================================

import { readFileSync } from "fs";
import { join, dirname } from "path";
import { fileURLToPath } from "url";

const __dirname = dirname(fileURLToPath(import.meta.url));
const PROJECT_DIR = join(__dirname, "..");

// --- Load live schema metadata ---
const metaPath = join(PROJECT_DIR, "db-export", "schema-meta.json");
const liveDB = JSON.parse(readFileSync(metaPath, "utf-8"));

// --- Load Prisma schema ---
const prismaPath = join(PROJECT_DIR, "..", "servicebook-admin", "prisma", "schema.prisma");
const prismaRaw = readFileSync(prismaPath, "utf-8");

// ============================================================================
// Parse Prisma schema into a structured format
// ============================================================================

function parsePrismaSchema(raw) {
  const models = {};
  const enumTypes = {};
  let currentModel = null;
  let currentBlock = null; // "model" or "enum"

  // Remove comments (both // and /* */)
  let cleaned = raw.replace(/\/\/.*$/gm, "").replace(/\/\*[\s\S]*?\*\//g, "");

  // Split into lines for processing
  const lines = cleaned.split("\n");

  for (const line of lines) {
    const trimmed = line.trim();

    // Skip empty/irrelevant
    if (!trimmed || trimmed.startsWith("generator") || trimmed.startsWith("datasource")) continue;

    // Model start
    const modelMatch = trimmed.match(/^model\s+(\w+)\s*\{$/);
    if (modelMatch) {
      currentModel = { name: modelMatch[1], fields: [], blockName: "@@map" };
      currentBlock = "model";
      continue;
    }

    // Enum start
    const enumMatch = trimmed.match(/^enum\s+(\w+)\s*\{$/);
    if (enumMatch) {
      currentModel = { name: enumMatch[1], values: [] };
      currentBlock = "enum";
      continue;
    }

    // Closing brace
    if (trimmed === "}") {
      if (currentModel) {
        if (currentBlock === "model") {
          models[currentModel.name] = currentModel;
        } else if (currentBlock === "enum") {
          enumTypes[currentModel.name] = currentModel;
        }
        currentModel = null;
        currentBlock = null;
      }
      continue;
    }

    if (!currentModel) continue;

    if (currentBlock === "model") {
      // Check for @@map
      const mapMatch = trimmed.match(/^@@map\("(.+)"\)$/);
      if (mapMatch) {
        currentModel.tableName = mapMatch[1];
        continue;
      }
      // Check for @@id, @@unique, @@index
      if (trimmed.startsWith("@@")) continue;

      // Parse field: fieldName FieldType @attributes
      const fieldMatch = trimmed.match(/^(\w+)\s+(\S+?)(\s*@.+)?$/);
      if (fieldMatch) {
        const fieldName = fieldMatch[1];
        let fieldType = fieldMatch[2];
        const attrs = fieldMatch[3] || "";

        // Strip ? before checking if it's a relation field
        const isOptional = fieldType.endsWith("?");
        if (isOptional) fieldType = fieldType.slice(0, -1);

        // Skip relation fields (those with just model names and no @db.)
        const isRelationField = /^[A-Z]/.test(fieldType) && !fieldType.includes("@db.") && fieldType !== "String" && fieldType !== "Int" && fieldType !== "Float" && fieldType !== "Boolean" && fieldType !== "DateTime" && fieldType !== "Decimal" && fieldType !== "Json";

        if (isRelationField) continue;

        // Extract @db.* type
        const dbMatch = attrs.match(/@db\.(\S+)/);
        let dbType = dbMatch ? dbMatch[1] : null;

        // Extract @map
        const mapMatch = attrs.match(/@map\("(.+)"\)/);
        const mappedName = mapMatch ? mapMatch[1] : null;

        // Check default
        const defaultMatch = attrs.match(/@default\((.+?)\)/);
        const defaultValue = defaultMatch ? defaultMatch[1] : null;

        // Map Prisma type to PostgreSQL type
        const prismaToPg = {
          "String": "text",
          "Int": "integer",
          "Float": "double precision",
          "Boolean": "boolean",
          "DateTime": "timestamp with time zone",
          "Decimal": "numeric",
          "Json": "jsonb",
          "BigInt": "bigint",
        };

        currentModel.fields.push({
          name: mappedName || fieldName,
          prismaName: fieldName,
          prismaType: fieldType,
          pgType: dbType ? dbType.replace(/\./g, " ") : (prismaToPg[fieldType] || fieldType.toLowerCase()),
          nullable: isOptional,
          default: defaultValue,
          mappedName,
        });
      }
    } else if (currentBlock === "enum") {
      const valMatch = trimmed.match(/^(\w+)/);
      if (valMatch) currentModel.values.push(valMatch[1]);
    }
  }

  return { models, enumTypes };
}

const prisma = parsePrismaSchema(prismaRaw);

// ============================================================================
// Build index: Prisma model -> SQL table name
// ============================================================================

const prismaTableMap = {}; // prismaModelName -> tableName
for (const [modelName, model] of Object.entries(prisma.models)) {
  const tableName = model.tableName || modelName.toLowerCase();
  prismaTableMap[modelName] = tableName;
}

// Reverse: tableName -> prismaModelName
const tableToModel = {};
for (const [modelName, tableName] of Object.entries(prismaTableMap)) {
  tableToModel[tableName] = modelName;
}

// ============================================================================
// Perform diff
// ============================================================================

const issues = [];
const summary = {};

// --- Tables in live DB but not in Prisma ---
for (const tname of Object.keys(liveDB.tables).sort()) {
  if (!tableToModel[tname]) {
    issues.push({ type: "missing_model", table: tname, msg: `Table "${tname}" exists in DB but has no Prisma model` });
    summary.missingModels = (summary.missingModels || 0) + 1;
  }
}

// --- Tables in Prisma but not in live DB ---
for (const [modelName, tableName] of Object.entries(prismaTableMap)) {
  if (!liveDB.tables[tableName]) {
    issues.push({ type: "missing_table", table: tableName, msg: `Prisma model "${modelName}" (@@map "${tableName}") has no matching table in DB` });
    summary.missingTables = (summary.missingTables || 0) + 1;
  }
}

// --- Column-level comparison ---
for (const [tname, liveTable] of Object.entries(liveDB.tables)) {
  const modelName = tableToModel[tname];
  if (!modelName) continue;

  const prismaModel = prisma.models[modelName];
  if (!prismaModel) continue;

  const liveCols = {};
  for (const c of liveTable.columns) liveCols[c.name] = c;

  const prismaCols = {};
  for (const f of prismaModel.fields) prismaCols[f.name] = f;

  // Columns in DB but not in Prisma
  for (const [cname, liveCol] of Object.entries(liveCols)) {
    if (!prismaCols[cname]) {
      issues.push({
        type: "missing_column",
        table: tname,
        column: cname,
        msg: `Column "${tname}.${cname}" (${liveCol.type}${liveCol.nullable ? "" : " NOT NULL"}${liveCol.default ? " DEFAULT " + liveCol.default : ""}) exists in DB but not in Prisma model "${modelName}"`,
      });
      summary.missingColumns = (summary.missingColumns || 0) + 1;
    }
  }

  // Columns in Prisma but not in DB
  for (const [cname, prismaCol] of Object.entries(prismaCols)) {
    if (!liveCols[cname]) {
      issues.push({
        type: "extra_column",
        table: tname,
        column: cname,
        msg: `Column "${tname}.${cname}" in Prisma model "${modelName}" does not exist in live DB`,
      });
      summary.extraColumns = (summary.extraColumns || 0) + 1;
    }
  }

  // Type/nullable/default mismatches for columns that exist in both
  for (const [cname, prismaCol] of Object.entries(prismaCols)) {
    const liveCol = liveCols[cname];
    if (!liveCol) continue;

    // Type check
    const prismaPgType = prismaCol.pgType.toLowerCase().replace(/\s+/g, " ");
    const livePgType = liveCol.type.toLowerCase().replace(/\s+/g, " ");
    if (prismaPgType !== livePgType && !isCompatibleType(prismaPgType, livePgType, prismaCol.prismaType)) {
      issues.push({
        type: "type_mismatch",
        table: tname,
        column: cname,
        msg: `Type mismatch "${tname}.${cname}": Prisma says ${prismaCol.prismaType} (${prismaPgType}), DB says ${liveCol.type}`,
      });
      summary.typeMismatches = (summary.typeMismatches || 0) + 1;
    }

    // Nullable check
    if (prismaCol.nullable !== liveCol.nullable) {
      issues.push({
        type: "nullable_mismatch",
        table: tname,
        column: cname,
        msg: `Nullable mismatch "${tname}.${cname}": Prisma says ${prismaCol.nullable}, DB says ${liveCol.nullable}`,
      });
      // This is common and less critical; just note it
      summary.nullableMismatches = (summary.nullableMismatches || 0) + 1;
    }
  }
}

// ============================================================================
// Output
// ============================================================================

console.log("=".repeat(72));
console.log("  Schema Diff: Live Supabase DB vs servicebook-admin Prisma Schema");
console.log("=".repeat(72));
console.log(`  DB tables:   ${Object.keys(liveDB.tables).length}`);
console.log(`  Prisma models: ${Object.keys(prisma.models).length}`);
console.log("=".repeat(72));
console.log("");

if (issues.length === 0) {
  console.log("✅ No differences found — schemas are in sync.\n");
} else {
  // Group by type
  const groups = {};
  for (const issue of issues) {
    (groups[issue.type] ||= []).push(issue);
  }

  for (const [type, items] of Object.entries(groups)) {
    console.log(`── ${type.replace(/_/g, " ").toUpperCase()} (${items.length}) ──`);
    for (const item of items) {
      console.log(`  ${item.msg}`);
    }
    console.log("");
  }

  console.log("=".repeat(72));
  console.log("  SUMMARY");
  console.log("=".repeat(72));
  for (const [key, val] of Object.entries(summary)) {
    console.log(`  ${key.replace(/([A-Z])/g, " $1").replace(/^./, s => s.toUpperCase())}: ${val}`);
  }
  console.log("");
}

// --- Generate Prisma update suggestions ---
console.log("=".repeat(72));
console.log("  SUGGESTED Prisma FIELD ADDITIONS");
console.log("=".repeat(72));
console.log("  (Copy-paste these into the corresponding Prisma models)");
console.log("");

let suggestionCount = 0;
for (const [tname, liveTable] of Object.entries(liveDB.tables)) {
  const modelName = tableToModel[tname];
  if (!modelName) continue;
  const prismaModel = prisma.models[modelName];
  if (!prismaModel) continue;

  const liveCols = {};
  for (const c of liveTable.columns) liveCols[c.name] = c;

  const prismaCols = {};
  for (const f of prismaModel.fields) prismaCols[f.name] = f;

  const missing = Object.keys(liveCols).filter(c => !prismaCols[c]);
  if (missing.length === 0) continue;

  console.log(`// --- ${modelName} (@@map("${tname}")) ---`);
  for (const cname of missing) {
    const col = liveCols[cname];
    const prismaType = pgTypeToPrisma(col);
    const isOptional = col.nullable ? "?" : "";
    const defaultAttr = col.default ? ` @default(${mapDefault(col.default)})` : "";
    const dbAttr = ` @db.${col.udt === "numeric" && col.precision && col.scale ? `Decimal(${col.precision}, ${col.scale})` : col.udt === "varchar" && col.length ? `VarChar(${col.length})` : col.udt}`;
    console.log(`  ${cname}${isOptional} ${prismaType}${defaultAttr}${dbAttr}`);
    suggestionCount++;
  }
  console.log("");
}

if (suggestionCount === 0) {
  console.log("  (none — all DB columns are already in Prisma)");
  console.log("");
}

// ============================================================================
// Helpers
// ============================================================================

function isCompatibleType(prismaPg, livePg, prismaType) {
  // Numeric vs Decimal
  if (prismaPg === "numeric" && livePg === "numeric") return true;
  if (prismaPg === "numeric" && livePg === "integer") return false;

  // text can be varchar in practice
  if (prismaPg === "text" && (livePg === "character varying" || livePg === "varchar" || livePg === "text")) return true;
  if (livePg === "text" && (prismaPg === "character varying" || prismaPg === "varchar" || prismaPg === "text")) return true;

  // boolean is boolean
  if (prismaPg === "boolean" && livePg === "boolean") return true;

  // JSON / JSONB
  if (prismaPg === "jsonb" && livePg === "jsonb") return true;

  // timestamp / timestamptz
  if (prismaPg.includes("timestamp") && livePg.includes("timestamp")) return true;

  // integer / int4
  if ((prismaPg === "integer" || prismaPg === "int4" || prismaPg === "int") && (livePg === "integer" || livePg === "int4" || livePg === "int")) return true;
  if ((livePg === "integer" || livePg === "int4" || livePg === "int") && (prismaPg === "integer" || prismaPg === "int4" || prismaPg === "int")) return true;

  // bigint / int8
  if ((prismaPg === "bigint" || prismaPg === "int8") && (livePg === "bigint" || livePg === "int8")) return true;

  // double precision / float8
  if ((prismaPg === "double precision" || prismaPg === "float8") && (livePg === "double precision" || livePg === "float8")) return true;

  return prismaPg === livePg;
}

function pgTypeToPrisma(col) {
  const type = col.type.toLowerCase();
  const udt = col.udt; // e.g., "numeric", "varchar", "text"

  if (udt === "uuid") return "String";
  if (udt === "text" || udt === "varchar" || udt === "character varying") return "String";
  if (udt === "boolean" || udt === "bool") return "Boolean";
  if (udt === "int" || udt === "int4" || udt === "integer") return "Int";
  if (udt === "int8" || udt === "bigint") return "BigInt";
  if (udt === "float8" || udt === "double precision") return "Float";
  if (udt === "numeric" || udt === "decimal") return "Decimal";
  if (udt === "jsonb" || udt === "json") return "Json";
  if (type.includes("timestamp")) return "DateTime";
  if (type === "date") return "DateTime";
  if (type === "time") return "DateTime";

  return "String"; // fallback
}

function mapDefault(defaultStr) {
  if (!defaultStr) return null;
  // Simplify common defaults
  if (defaultStr === "gen_random_uuid()") return "uuid()";
  if (defaultStr === "now()" || defaultStr === "CURRENT_TIMESTAMP" || defaultStr.includes("now()")) return "now()";
  if (defaultStr === "true") return "true";
  if (defaultStr === "false") return "false";
  if (defaultStr === "0") return "0";
  if (defaultStr === "'[]'::jsonb" || defaultStr === "'[]'::json") return "[]";
  if (defaultStr === "'{}'::jsonb" || defaultStr === "'{}'::json") return "{}";
  if (/^'-?\d+'$/.test(defaultStr)) return defaultStr.replace(/^'(.*)'$/, "$1");
  if (/^['\"]/.test(defaultStr)) return defaultStr;
  // numeric defaults like 0.00
  if (/^\d+\.\d+$/.test(defaultStr)) return defaultStr;
  return null; // complex default, keep null
}
