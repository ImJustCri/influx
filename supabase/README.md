# Supabase security hardening

Apply the migrations in filename order, then deploy `join-group-by-code`. The function depends on the `public.join_group_by_code(text)` RPC created by the second migration.

```bash
supabase functions deploy join-group-by-code --project-ref YOUR_PROJECT_REF
psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f supabase/tests/verify_security_hardening.sql
```

The RLS migration adds private authorization helpers in `app_private`, restricts expense and period writes, limits profile/membership reads to own or shared-group data, and removes public execution from `expire_group_periods()`. The existing postgres-owned cron job retains access.

The join migration adds a caller-authenticated RPC with a five-attempt per-user minute window. It locks the group row before checking capacity, makes repeat joins idempotent, and assigns the `member` role to new memberships. The rate-limit table has RLS enabled and no anonymous or authenticated table privileges.

The Edge Function uses the caller's JWT and the publishable/anonymous key. It does not use a service-role key. Keep JWT verification enabled when deploying it.

## Role policy fix

`20261220185511_fix_profile_group_role_policies.sql` replaces self-referential `profile_group` UPDATE/DELETE checks with private admin/owner helpers. The app now writes `member` for regular members, while the policies also accept legacy `user` values during the transition.

`tests/rehearse_role_policy_fix.sql` applies the fix, changes and restores an existing member's role inside a transaction, and rolls back all test changes. It requires explicit approval before use:

```bash
psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f supabase/tests/rehearse_role_policy_fix.sql
```

`rollback/rollback_role_policy_fix.sql` restores the exact pre-fix policies and removes the new helper and migration-history entry if the fix deployment fails.

The role-change rehearsal passed on live Influx on 2026-12-20 with matching before/after fingerprint `722c7eb1605394bcd5895e23b867c691`; no rehearsal role changes were retained. The fix was then applied as migration version `20261220185950`, and both role-policy and original security verification passed.

## Rollback

`rollback/rollback_security_hardening.sql` restores the exact policies, expiration function, and privileges captured before these changes. It removes only the objects added by these migrations. Run it as one transaction:

```bash
psql "$DATABASE_URL" --single-transaction -v ON_ERROR_STOP=1 -f supabase/rollback/rollback_security_hardening.sql
psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f supabase/tests/verify_rollback.sql
```

The rollback restores the previous, less restrictive behavior and should only be used to revert a failed deployment. Redeploy `backups/join-group-by-code.v6.index.ts.txt` to restore the previous Edge Function; the backup matches the live v6 source byte-for-byte.

`tests/rehearse_rollback.sql` applies both migrations, verifies them, runs the rollback, verifies the original state, and rolls back the rehearsal itself. It briefly executes DDL on the target database and requires explicit approval before use:

```bash
psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f supabase/tests/rehearse_rollback.sql
```

The database rollback was execution-tested on live Influx on 2026-12-20 using the transactional rehearsal. Both migrations and the rollback completed, all assertions passed, and the before/after state fingerprint `475a69ff848e0a4285fa70a7ed45d982` matched. No rehearsal changes were retained. The original Edge Function v6 backup has not been rollback-redeployed; the successful security deployment is running v7.
