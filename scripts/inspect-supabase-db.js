#!/usr/bin/env node
// =============================================================================
// ServiceBook — Inspect Live Supabase Database Schema
// =============================================================================
// Connects to the Supabase PostgreSQL database and extracts the full schema:
// tables, columns, types, defaults, constraints, indexes, and RLS policies.
// Outputs JSON to stdout or a file.
//
// Usage:
//   node scripts/inspect-supabase-db.js
//   DATABASE_URL="..." node scripts/inspect-supabase-db.js
//   node scripts/inspect-supabase-db.js --file db-export/schema-meta.json
// =============================================================================

import { readFileSync, writeFileSync, mkdirSync } from "fs";
import { dirname, join } from "path";
import { fileURLToPath } from "url";

const __dirname = dirname(fileURLToPath(import.meta.url));
const PROJECT_DIR = join(__dirname, "..");

// --- Load DATABASE_URL ---
let DATABASE_URL = process.env.DATABASE_URL;

if (!DATABASE_URL) {
  try {
    const envContent = readFileSync(join(PROJECT_DIR, ".env"), "utf-8");
    const match = envContent.match(/^DATABASE_URL=(.+)$/m);
    if (match) DATABASE_URL = match[1].trim().replace(/^["']|["']$/g, "");
  } catch {
    // no .env file
  }
}

if (!DATABASE_URL) {
  console.error("ERROR: DATABASE_URL is not set.");
  console.error("Set it as an env var or create SRS/.env");
  process.exit(1);
}

const parseArgs = () => {
  const args = process.argv.slice(2);
  const flags = {};
  for (let i = 0; i < args.length; i++) {
    if (args[i] === "--file" && args[i + 1]) {
      flags.file = args[i + 1];
      i++;
    }
  }
  return flags;
};

const { file: outputFile } = parseArgs();

// --- Connect via pg ---
import pg from "pg";

async function main() {
  const pool = new pg.Pool({
    connectionString: DATABASE_URL,
    max: 1,
  });

  console.error("Connecting to database...");

  try {
    // Test connection
    const { rows: version } = await pool.query("SELECT version()");
    console.error("Connected:", version[0].version.split(",")[0]);

    const schema = {
      version: version[0].version,
      exported_at: new Date().toISOString(),
      tables: {},
      enums: [],
    };

    // --- Enums ---
    const { rows: enumTypes } = await pool.query(`
      SELECT t.typname AS name, array_agg(e.enumlabel ORDER BY e.enumsortorder) AS values
      FROM pg_type t
      JOIN pg_enum e ON t.oid = e.enumtypid
      JOIN pg_catalog.pg_namespace n ON n.oid = t.typnamespace
      WHERE n.nspname = 'public'
      GROUP BY t.typname
    `);
    for (const et of enumTypes) {
      schema.enums.push({ name: et.name, values: et.values });
    }

    // --- Tables ---
    const { rows: tableList } = await pool.query(`
      SELECT tablename
      FROM pg_tables
      WHERE schemaname = 'public'
      ORDER BY tablename
    `);

    for (const { tablename } of tableList) {
      const tableInfo = { columns: [], indexes: [], policies: [], primaryKey: null, foreignKeys: [] };

      // Columns
      const { rows: columns } = await pool.query(
        `SELECT
          column_name,
          is_nullable,
          data_type,
          udt_name,
          character_maximum_length,
          numeric_precision,
          numeric_scale,
          column_default,
          ordinal_position
        FROM information_schema.columns
        WHERE table_schema = 'public' AND table_name = $1
        ORDER BY ordinal_position`,
        [tablename]
      );

      for (const col of columns) {
        const colInfo = {
          name: col.column_name,
          type: col.data_type,
          udt: col.udt_name,
          nullable: col.is_nullable === "YES",
          default: col.column_default || null,
          length: col.character_maximum_length || null,
          precision: col.numeric_precision || null,
          scale: col.numeric_scale || null,
        };
        tableInfo.columns.push(colInfo);
      }

      // Primary key
      const { rows: pk } = await pool.query(
        `SELECT
          tc.constraint_name,
          kcu.column_name
        FROM information_schema.table_constraints tc
        JOIN information_schema.key_column_usage kcu
          ON tc.constraint_name = kcu.constraint_name
          AND tc.table_schema = kcu.table_schema
        WHERE tc.table_schema = 'public'
          AND tc.table_name = $1
          AND tc.constraint_type = 'PRIMARY KEY'
        ORDER BY kcu.ordinal_position`,
        [tablename]
      );
      if (pk.length > 0) {
        tableInfo.primaryKey = {
          name: pk[0].constraint_name,
          columns: pk.map((r) => r.column_name),
        };
      }

      // Foreign keys
      const { rows: fks } = await pool.query(
        `SELECT
          tc.constraint_name,
          kcu.column_name,
          ccu.table_name AS foreign_table_name,
          ccu.column_name AS foreign_column_name
        FROM information_schema.table_constraints tc
        JOIN information_schema.key_column_usage kcu
          ON tc.constraint_name = kcu.constraint_name
          AND tc.table_schema = kcu.table_schema
        JOIN information_schema.constraint_column_usage ccu
          ON ccu.constraint_name = tc.constraint_name
          AND ccu.table_schema = tc.table_schema
        WHERE tc.table_schema = 'public'
          AND tc.table_name = $1
          AND tc.constraint_type = 'FOREIGN KEY'`,
        [tablename]
      );
      for (const fk of fks) {
        tableInfo.foreignKeys.push({
          name: fk.constraint_name,
          column: fk.column_name,
          references: { table: fk.foreign_table_name, column: fk.foreign_column_name },
        });
      }

      // Indexes
      const { rows: indexes } = await pool.query(
        `SELECT
          indexname,
          indexdef
        FROM pg_indexes
        WHERE schemaname = 'public' AND tablename = $1
        ORDER BY indexname`,
        [tablename]
      );
      for (const idx of indexes) {
        tableInfo.indexes.push({
          name: idx.indexname,
          definition: idx.indexdef,
        });
      }

      // RLS policies
      const { rows: policies } = await pool.query(
        `SELECT
          policyname,
          permissive,
          roles,
          cmd,
          qual,
          with_check
        FROM pg_policies
        WHERE schemaname = 'public' AND tablename = $1
        ORDER BY policyname`,
        [tablename]
      );
      for (const pol of policies) {
        tableInfo.policies.push({
          name: pol.policyname,
          permissive: pol.permissive,
          roles: pol.roles,
          command: pol.cmd,
          using: pol.qual,
          check: pol.with_check,
        });
      }

      schema.tables[tablename] = tableInfo;
    }

    // --- Output ---
    const output = JSON.stringify(schema, null, 2);

    if (outputFile) {
      const absPath = join(PROJECT_DIR, outputFile);
      mkdirSync(dirname(absPath), { recursive: true });
      writeFileSync(absPath, output);
      console.error(`Schema saved to ${absPath}`);
      console.log(absPath);
    } else {
      console.log(output);
    }
  } finally {
    await pool.end();
  }
}

main().catch((err) => {
  console.error("Error:", err.message);
  process.exit(1);
});
