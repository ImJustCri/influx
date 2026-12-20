\set ON_ERROR_STOP on

BEGIN;
\ir ../migrations/20261220185511_fix_profile_group_role_policies.sql
\ir verify_role_policy_fix.sql
\ir verify_security_hardening.sql

SELECT
  g.created_by AS owner_id,
  g.id AS group_id,
  target.profile_id AS target_id,
  target.role AS old_role,
  CASE WHEN target.role = 'admin' THEN 'member' ELSE 'admin' END AS expected_role
FROM public."group" AS g
JOIN public.profile_group AS owner_membership
  ON owner_membership.group_id = g.id
  AND owner_membership.profile_id = g.created_by
  AND owner_membership.role = 'admin'
JOIN public.profile_group AS target
  ON target.group_id = g.id
  AND target.profile_id <> g.created_by
ORDER BY g.created_at, target.profile_id
LIMIT 1
\gset

SET ROLE authenticated;
SELECT set_config('request.jwt.claim.sub', :'owner_id', true);

UPDATE public.profile_group
SET role = :'expected_role'
WHERE group_id = :'group_id'
  AND profile_id = :'target_id';

SELECT role = :'expected_role' AS role_update_passed
FROM public.profile_group
WHERE group_id = :'group_id'
  AND profile_id = :'target_id'
\gset

\if :role_update_passed
\else
\quit 1
\endif

UPDATE public.profile_group
SET role = :'old_role'
WHERE group_id = :'group_id'
  AND profile_id = :'target_id';

SELECT role = :'old_role' AS role_restore_passed
FROM public.profile_group
WHERE group_id = :'group_id'
  AND profile_id = :'target_id'
\gset

\if :role_restore_passed
\else
\quit 1
\endif

RESET ROLE;
ROLLBACK;

SELECT to_regprocedure('app_private.is_group_owner(uuid)') IS NULL AS helper_rolled_back
\gset

\if :helper_rolled_back
\else
\quit 1
\endif

SELECT 'role policy rehearsal passed; no changes retained' AS result;
