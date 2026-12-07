# ServiceBook SRS — retired

> **Status: retired (2026-12-07).** This repository documented the superseded
> Supabase/PostgreSQL product and is not part of the revision-2 delivery.

The source of truth for revision 2 is the 88-page
`ServiceBook Management(SBMS) Requirement Analysis and Design Report-1.pdf`.
Its implementation documentation lives in:

| Document | Location |
|---|---|
| Requirements extract and open questions | [`api/docs/SBMS-REQUIREMENTS-EXTRACT.md`](../api/docs/SBMS-REQUIREMENTS-EXTRACT.md) |
| Roles and permissions matrix (4 roles / 18 permissions / 42 grants) | [`api/docs/ROLES-MATRIX.md`](../api/docs/ROLES-MATRIX.md) |
| API contract of record | [`api/docs/API-CONTRACT.md`](../api/docs/API-CONTRACT.md) |
| Schema and migrations | [`api/docs/SCHEMA.md`](../api/docs/SCHEMA.md), `api/src/migrations/` |
| Architecture decisions | [`api/docs/DECISIONS.md`](../api/docs/DECISIONS.md) |
| Developer documentation | [`technical/docs/`](../technical/docs/) |
| Client and provider guides | [`guide-docs/`](../guide-docs/) |

## Why it is retired

- It describes Supabase/PostgreSQL, direct client database access and a
  pharmacy-specific actor model. Revision 2 uses Express + TypeORM + MySQL,
  `/api/v1` only, and four actors (`client`, `provider`, `support_agent`,
  `administrator`).
- Its deployment table names portals and repositories that no longer exist.
- The database exports and SQL in `legacy/` are historical artefacts. They are
  **not** migration sources; do not apply them.

## Historical content

The former documents, SQL, database exports and generated PDFs are preserved
under [`legacy/`](./legacy/) for audit history only.
