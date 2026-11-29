#!/usr/bin/env node
// =============================================================================
// ServiceBook — Update Prisma Schema from Live DB
// =============================================================================
// Reads the live DB schema (from schema-meta.json) and the existing Prisma
// schema, then generates an updated Prisma schema that matches the live DB.
//
// Usage:
//   node scripts/update-prisma-schema.js > ../servicebook-admin/prisma/schema.prisma
//   (or pipe to a temp file, then copy)
// =============================================================================

import { readFileSync, writeFileSync } from "fs";
import { join, dirname } from "path";
import { fileURLToPath } from "url";

const __dirname = dirname(fileURLToPath(import.meta.url));
const PROJECT_DIR = join(__dirname, "..");
const PRISMA_PATH = join(PROJECT_DIR, "..", "servicebook-admin", "prisma", "schema.prisma");

// --- Load live DB metadata ---
const meta = JSON.parse(readFileSync(join(PROJECT_DIR, "db-export", "schema-meta.json"), "utf-8"));

// --- Load existing Prisma schema (for header/comments/generator/datasource) ---
const existingPrisma = readFileSync(PRISMA_PATH, "utf-8");

// ============================================================================
// Typing maps
// ============================================================================

const pgToPrisma = {
  uuid: { type: "String", db: "Uuid" },
  text: { type: "String", db: "Text" },
  "character varying": { type: "String", db: "VarChar" },
  varchar: { type: "String", db: "VarChar" },
  boolean: { type: "Boolean", db: "Boolean" },
  bool: { type: "Boolean", db: "Boolean" },
  integer: { type: "Int", db: "Int" },
  int4: { type: "Int", db: "Int" },
  bigint: { type: "BigInt", db: "BigInt" },
  int8: { type: "BigInt", db: "BigInt" },
  real: { type: "Float", db: "Float" },
  "double precision": { type: "Float", db: "Float" },
  float8: { type: "Float", db: "Float" },
  numeric: { type: "Decimal", db: null }, // precision handled separately
  decimal: { type: "Decimal", db: null },
  jsonb: { type: "Json", db: "JsonB" },
  json: { type: "Json", db: "Json" },
  date: { type: "DateTime", db: "Date" },
  "timestamp with time zone": { type: "DateTime", db: "Timestamptz" },
  "timestamp without time zone": { type: "DateTime", db: "Timestamp" },
  timestamptz: { type: "DateTime", db: "Timestamptz" },
  "time with time zone": { type: "DateTime", db: "Timetz" },
  "time without time zone": { type: "DateTime", db: "Time" },
};

function colToPrisma(col, isId = false) {
  const baseType = pgToPrisma[col.type] || pgToPrisma[col.udt] || { type: "String", db: "Text" };
  const parts = [];

  const name = col.name.replace(/\s+/g, "_");
  parts.push(name);

  // Optional
  if (!col.nullable && !col.default && !isId) {
    parts.push(baseType.type);
  } else {
    parts.push(baseType.type + "?");
  }

  // @id
  if (isId) {
    parts.push("@id @default(uuid())");
  }

  // @default
  if (col.default && !isId) {
    let d = col.default;
    if (d.includes("gen_random_uuid()")) d = "uuid()";
    else if (d === "now()" || d === "CURRENT_TIMESTAMP") d = "now()";
    d = d.replace(/::jsonb?/g, "");
    parts.push(`@default(${d})`);
  }

  // @db.*
  if (baseType.db && !isId) {
    const udt = col.udt;
    if (udt === "numeric" && col.precision && col.scale) {
      parts.push(`@db.Decimal(${col.precision}, ${col.scale})`);
    } else if (udt === "varchar" && col.length) {
      parts.push(`@db.VarChar(${col.length})`);
    } else if (baseType.db !== "Text") {
      parts.push(`@db.${baseType.db}`);
    }
  }

  return parts.join(" ");
}

// ============================================================================
// Generate model definitions from live DB
// ============================================================================

const timestampCols = ["created_at", "updated_at"];
const ignoredCols = new Set(timestampCols);
const fkTables = {};

// Collect foreign key references for adding relations
for (const [tname, t] of Object.entries(meta.tables)) {
  for (const fk of t.foreignKeys || []) {
    if (!fkTables[fk.references.table]) fkTables[fk.references.table] = [];
    fkTables[fk.references.table].push({ table: tname, column: fk.column, ref: fk.references.column });
  }
}

function generateModel(tableName) {
  const t = meta.tables[tableName];
  if (!t) return null;

  const modelName = toModelName(tableName);

  const lines = [];
  lines.push(`model ${modelName} {`);

  const cols = t.columns;
  let hasId = false;

  for (const col of cols) {
    const isPk = t.primaryKey && t.primaryKey.columns.includes(col.name);
    if (isPk) hasId = true;

    if (isPk && col.udt === "uuid" && col.default && col.default.includes("gen_random_uuid()")) {
      lines.push(`  ${col.name} String @id @default(uuid()) @db.Uuid`);
      continue;
    }

    if (isPk) {
      lines.push(`  ${colToPrisma(col, true)}`);
      continue;
    }

    // Convert snake_case to camelCase for Prisma field name, keep @map
    // But actually, let's keep the column name as-is for simplicity
    const prismaField = colToPrisma(col);
    lines.push(`  ${prismaField}`);
  }

  // Add @@map
  lines.push("");
  if (tableName !== toSnakeCase(modelName)) {
    lines.push(`  @@map("${tableName}")`);
  }

  lines.push("}");
  lines.push("");

  return lines.join("\n");
}

// ============================================================================
// Generate the full schema
// ============================================================================

const outLines = [];

// Extract header (comments, generator, datasource) from existing schema
const headerLines = existingPrisma.split("\n").slice(0, 12);
outLines.push(headerLines.join("\n"));
outLines.push("");

// Generate models for all tables in the live DB
const tableOrder = [
  "profiles", "sellers", "categories", "brands", "products",
  "variant_options", "variant_values", "variant_combinations", "variant_combination_values",
  "carts", "cart_items", "addresses", "bookmarks",
  "orders", "order_items", "order_status_history", "payments",
  "reviews", "seller_reviews", "wishlists", "wishlist_items",
  "chats", "chat_participants", "messages", "notifications",
  "banners", "static_pages", "settings",
  "promotions", "offer_products",
  "payment_methods", "loyalty_points", "loyalty_transactions",
  "analytics",
  "featured_product_payments", "pharmacy_subscriptions",
];

for (const tname of tableOrder) {
  if (!meta.tables[tname]) {
    console.error(`Table "${tname}" not found in live DB, skipping`);
    continue;
  }
  outLines.push(generateModel(tname));
}

const output = outLines.join("\n");

// Write to a temp file for review
const tmpPath = join(PROJECT_DIR, "db-export", "prisma-schema-updated.prisma");
writeFileSync(tmpPath, output);
console.error(`Updated schema written to ${tmpPath}`);
console.error(`Models: ${tableOrder.filter(t => meta.tables[t]).length}`);
console.log(output);
}

// ============================================================================
// Helpers
// ============================================================================

function toModelName(tableName) {
  const map = {
    profiles: "Profile",
    sellers: "Pharmacy",
    categories: "Category",
    brands: "Brand",
    products: "Product",
    variant_options: "VariantOption",
    variant_values: "VariantValue",
    variant_combinations: "VariantCombination",
    variant_combination_values: "VariantCombinationValue",
    carts: "Cart",
    cart_items: "CartItem",
    addresses: "Address",
    bookmarks: "Bookmark",
    orders: "Order",
    order_items: "OrderItem",
    order_status_history: "OrderStatusHistory",
    payments: "Payment",
    reviews: "Review",
    seller_reviews: "SellerReview",
    wishlists: "Wishlist",
    wishlist_items: "WishlistItem",
    chats: "Chat",
    chat_participants: "ChatParticipant",
    messages: "Message",
    notifications: "Notification",
    banners: "Banner",
    static_pages: "StaticPage",
    settings: "Setting",
    promotions: "Promotion",
    offer_products: "OfferProduct",
    payment_methods: "PaymentMethod",
    loyalty_points: "LoyaltyPoint",
    loyalty_transactions: "LoyaltyTransaction",
    analytics: "Analytics",
    featured_product_payments: "FeaturedProductPayment",
    pharmacy_subscriptions: "PharmacySubscription",
  };
  return map[tableName] || tableName.replace(/_./g, s => s[1].toUpperCase()).replace(/^./, s => s.toUpperCase());
}

function toSnakeCase(str) {
  return str.replace(/[A-Z]/g, s => "_" + s.toLowerCase()).replace(/^_/, "");
}
