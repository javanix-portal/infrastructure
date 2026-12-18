# Database recovery

CNPG backup/restore is platform-owned; apps have no backup job or independent RPO. No verified production backup/recovery
procedure is configured in this repository yet (see [TODO](../../TODO.md)). This checklist does not substitute for a backup
or provide an executable CNPG recovery recipe. Until backup and restore are exercised, the node's volume is the only copy.

## Before recovery

- Identify the actual backup/recovery method, recovery point, target database/role/schema and app image compatible with it.
- Stop app writers and Flyway startup (scale the app deployment to zero); confirm no app pod remains.
- Preserve the replaced database/state until validation succeeds. Ensure the role credential and app-side Secret agree.
- Treat backups as sensitive: they contain users and may contain provider/license keys. App runbooks identify special data.
- Have the platform operator perform its tested recovery into the chosen target. Do not run an app against a half-restored database.

## Validate

Record and compare source/restored row counts (including Flyway and session tables). For schema public, the existing
PostgreSQL check can be run on both databases, using the actual primary pod and database name:

```sql
SELECT tablename,
  (xpath('/row/n/text()', query_to_xml(
    format('select count(*) as n from %I.%I', schemaname, tablename), false, true, '')))[1]::text AS rows
FROM pg_tables WHERE schemaname = 'public' ORDER BY tablename;
```

Counts are meaningful only against a recorded recovery point; writes after the backup may be lost.
Restart the compatible app image, check Flyway validation/readiness, and sign in as an existing user.
Validate that user's data, a second user's isolation and app-specific checks from its runbook. Restored sessions may remain valid.
If validation fails, stop writers again and let the platform operator recover the preserved state; do not improvise a schema downgrade.
A PostgreSQL major upgrade uses the same data/application validation steps after the platform upgrade procedure.
