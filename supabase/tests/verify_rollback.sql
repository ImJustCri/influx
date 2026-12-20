DO $test$
DECLARE
  v_expression text;
BEGIN
  SELECT with_check INTO v_expression
  FROM pg_policies
  WHERE schemaname = 'public'
    AND tablename = 'expense'
    AND policyname = 'Enable insert for authenticated users only'
    AND cmd = 'INSERT';

  IF v_expression IS DISTINCT FROM 'true' THEN
    RAISE EXCEPTION 'expense rollback verification failed';
  END IF;

  SELECT with_check INTO v_expression
  FROM pg_policies
  WHERE schemaname = 'public'
    AND tablename = 'groupPeriod'
    AND policyname = 'Group admins create period'
    AND cmd = 'INSERT';

  IF v_expression IS NULL OR v_expression NOT LIKE '%pg.group_id = pg.group_id%' THEN
    RAISE EXCEPTION 'groupPeriod INSERT rollback verification failed';
  END IF;

  SELECT with_check INTO v_expression
  FROM pg_policies
  WHERE schemaname = 'public'
    AND tablename = 'groupPeriod'
    AND policyname = 'Admins can update active group periods'
    AND cmd = 'UPDATE';

  IF v_expression IS NULL OR v_expression NOT LIKE '%pg.group_id = pg.group_id%' THEN
    RAISE EXCEPTION 'groupPeriod UPDATE rollback verification failed';
  END IF;

  SELECT qual INTO v_expression
  FROM pg_policies
  WHERE schemaname = 'public'
    AND tablename = 'profile_group'
    AND policyname = 'Enable read access for all users'
    AND cmd = 'SELECT';

  IF v_expression IS DISTINCT FROM 'true' THEN
    RAISE EXCEPTION 'profile_group rollback verification failed';
  END IF;

  SELECT qual INTO v_expression
  FROM pg_policies
  WHERE schemaname = 'public'
    AND tablename = 'profilo'
    AND policyname = 'Enable read for authenticated users only'
    AND cmd = 'SELECT';

  IF v_expression IS DISTINCT FROM 'true' THEN
    RAISE EXCEPTION 'profilo rollback verification failed';
  END IF;

  IF NOT has_function_privilege('anon', 'public.expire_group_periods()'::regprocedure, 'EXECUTE')
    OR NOT has_function_privilege('authenticated', 'public.expire_group_periods()'::regprocedure, 'EXECUTE')
    OR NOT has_function_privilege('service_role', 'public.expire_group_periods()'::regprocedure, 'EXECUTE')
    OR NOT has_function_privilege('postgres', 'public.expire_group_periods()'::regprocedure, 'EXECUTE') THEN
    RAISE EXCEPTION 'expiration privilege rollback verification failed';
  END IF;

  IF to_regprocedure('public.join_group_by_code(text)') IS NOT NULL
    OR to_regclass('public.group_join_rate_limits') IS NOT NULL
    OR to_regnamespace('app_private') IS NOT NULL THEN
    RAISE EXCEPTION 'new object rollback verification failed';
  END IF;
END;
$test$;

SELECT 'rollback verification passed' AS result;
