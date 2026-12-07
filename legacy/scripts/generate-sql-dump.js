// =============================================================================
// ServiceBook — Generate SQL Schema Dump from Live DB Metadata
// =============================================================================
// Reads db-export/schema-meta.json and outputs CREATE TABLE SQL.
//
// Usage:
//   node scripts/generate-sql-dump.js > db-export/export-YYYY-MM-DD-schema-only.sql
// =============================================================================

import { readFileSync, writeFileSync, mkdirSync } from "fs";
import { join, dirname } from "path";
import { fileURLToPath } from "url";

const __dirname = dirname(fileURLToPath(import.meta.url));
const PROJECT_DIR = join(__dirname, "..");

const metaPath = join(PROJECT_DIR, "db-export", "schema-meta.json");
const { tables, enums } = JSON.parse(readFileSync(metaPath, "utf-8"));

const typeMap = {
  "uuid": "uuid",
  "text": "text",
  "boolean": "boolean",
  "integer": "integer",
  "numeric": "numeric",
  "bigint": "bigint",
  "double precision": "double precision",
  "real": "real",
  "jsonb": "jsonb",
  "json": "json",
  "date": "date",
  "timestamp with time zone": "timestamptz",
  "timestamp without time zone": "timestamp",
  "time with time zone": "timetz",
  "time without time zone": "time",
  "character varying": "varchar",
  "character": "char",
};

const lines = [];

lines.push("-- ============================================================================");
lines.push(`-- ServiceBook Live Database Schema — Exported ${new Date().toISOString().split("T")[0]}`);
lines.push("-- Source: Generated from live Supabase PostgreSQL 17.6");
lines.push("-- ============================================================================");
lines.push("");

// Enums
for (const e of enums) {
  const vals = typeof e.values === "string"
    ? e.values.replace(/^{|}$/g, "").split(",")
    : e.values;
  lines.push(`CREATE TYPE public.${e.name} AS ENUM (${vals.map(v => `'${v}'`).join(", ")});`);
}
if (enums.length > 0) lines.push("");

// Tables
const tableNames = Object.keys(tables).sort();
for (const tname of tableNames) {
  const t = tables[tname];
  const colDefs = [];

  for (const col of t.columns) {
    let sqlType = typeMap[col.type] || col.type;
    if (col.udt === "numeric" && col.precision && col.scale) {
      sqlType = `numeric(${col.precision}, ${col.scale})`;
    }
    if (col.udt === "varchar" && col.length) {
      sqlType = `varchar(${col.length})`;
    }

    const def = [`  ${col.name} ${sqlType}`];
    if (!col.nullable) def.push("NOT NULL");
    if (col.default) {
      let d = col.default;
      // Simplify gen_random_uuid() default
      if (d.includes("gen_random_uuid()")) d = "gen_random_uuid()";
      // Simplify now() default
      if (d === "now()" || d === "CURRENT_TIMESTAMP" || d === "statement_timestamp()") d = "now()";
      def.push(`DEFAULT ${d}`);
    }
    colDefs.push(def.join(" "));
  }

  // Primary key
  if (t.primaryKey) {
    const pkCols = t.primaryKey.columns.join(", ");
    colDefs.push(`  CONSTRAINT ${t.primaryKey.name} PRIMARY KEY (${pkCols})`);
  }

  // Foreign keys
  for (const fk of t.foreignKeys) {
    colDefs.push(`  CONSTRAINT ${fk.name} FOREIGN KEY (${fk.column}) REFERENCES public.${fk.references.table}(${fk.references.column})`);
  }

  lines.push(`CREATE TABLE public.${tname} (`);
  lines.push(colDefs.join(",\n"));
  lines.push(");");
  lines.push("");
}

// Indexes
for (const tname of tableNames) {
  const t = tables[tname];
  for (const idx of t.indexes) {
    // Skip primary key indexes (already defined)
    if (idx.name.startsWith(tname + "_pkey") || (t.primaryKey && idx.name === t.primaryKey.name)) continue;
    // Skip unique indexes that match foreign key constraints
    lines.push(`${idx.definition.replace(/^CREATE /, "CREATE ")};`);
  }
}
if (Object.values(tables).some(t => t.indexes.length > 0)) lines.push("");

// Helper to parse PostgreSQL array string like "{a,b,c}" -> ["a", "b", "c"]
const parsePGArray = (v) => {
  if (Array.isArray(v)) return v;
  if (typeof v === "string" && v.startsWith("{")) return v.replace(/^{|}$/g, "").split(",").filter(Boolean);
  return [];
};

// RLS
for (const tname of tableNames) {
  const t = tables[tname];
  if (t.policies.length > 0) {
    lines.push(`ALTER TABLE public.${tname} ENABLE ROW LEVEL SECURITY;`);
    for (const pol of t.policies) {
      const roles = parsePGArray(pol.roles);
      const rolesStr = roles.length > 0 ? ` TO ${roles.join(", ")}` : "";
      const using = pol.using ? ` USING (${pol.using})` : "";
      const check = pol.check ? ` WITH CHECK (${pol.check})` : "";
      lines.push(`CREATE POLICY "${pol.name}" ON public.${tname} FOR ${pol.command}${rolesStr}${using}${check};`);
    }
    lines.push("");
  }
}

const output = lines.join("\n");

// Write
const dateStr = new Date().toISOString().split("T")[0];
const outDir = join(PROJECT_DIR, "db-export");
const outFile = join(outDir, `export-${dateStr}-schema-only.sql`);
mkdirSync(outDir, { recursive: true });
writeFileSync(outFile, output);

console.error(`SQL dump written to ${outFile}`);
console.log(outFile);
