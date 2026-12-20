\set ON_ERROR_STOP on

BEGIN;
\ir ../migrations/20261220182513_harden_rls_and_function_access.sql
\ir ../migrations/20261220182514_secure_group_join.sql
\ir verify_security_hardening.sql
\ir ../rollback/rollback_security_hardening.sql
\ir verify_rollback.sql
ROLLBACK;

\ir verify_rollback.sql
SELECT 'rollback rehearsal passed; no rehearsal changes retained' AS result;
