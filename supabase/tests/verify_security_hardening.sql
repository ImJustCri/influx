DO $test$
DECLARE
  v_qual text;
  v_with_check text;
  v_definition text;
  v_config text[];
  v_rls_enabled boolean;
BEGIN
  SELECT qual, with_check
  INTO v_qual, v_with_check
  FROM pg_policies
  WHERE schemaname = 'public'
    AND tablename = 'expense'
    AND policyname = 'Enable insert for authenticated users only'
    AND cmd = 'INSERT';

  IF NOT FOUND OR v_with_check IS NULL
    OR v_with_check NOT LIKE '%auth.uid()%'
    OR v_with_check NOT LIKE '%app_private.is_group_member%' THEN
    RAISE EXCEPTION 'expense INSERT policy verification failed';
  END IF;

  SELECT with_check
  INTO v_with_check
  FROM pg_policies
  WHERE schemaname = 'public'
    AND tablename = 'groupPeriod'
    AND policyname = 'Group admins create period'
    AND cmd = 'INSERT';

  IF NOT FOUND OR v_with_check IS NULL
    OR v_with_check NOT LIKE '%app_private.is_group_admin%' THEN
    RAISE EXCEPTION 'groupPeriod INSERT policy verification failed';
  END IF;

  SELECT with_check
  INTO v_with_check
  FROM pg_policies
  WHERE schemaname = 'public'
    AND tablename = 'groupPeriod'
    AND policyname = 'Admins can update active group periods'
    AND cmd = 'UPDATE';

  IF NOT FOUND OR v_with_check IS NULL
    OR v_with_check NOT LIKE '%app_private.is_group_admin%' THEN
    RAISE EXCEPTION 'groupPeriod UPDATE policy verification failed';
  END IF;

  SELECT qual
  INTO v_qual
  FROM pg_policies
  WHERE schemaname = 'public'
    AND tablename = 'profile_group'
    AND policyname = 'Members can view group memberships'
    AND cmd = 'SELECT';

  IF NOT FOUND OR v_qual IS NULL
    OR v_qual = 'true'
    OR v_qual NOT LIKE '%app_private.is_group_member%' THEN
    RAISE EXCEPTION 'profile_group SELECT policy verification failed';
  END IF;

  SELECT qual
  INTO v_qual
  FROM pg_policies
  WHERE schemaname = 'public'
    AND tablename = 'profilo'
    AND policyname = 'Users can view own and shared group profiles'
    AND cmd = 'SELECT';

  IF NOT FOUND OR v_qual IS NULL
    OR v_qual = 'true'
    OR v_qual NOT LIKE '%app_private.is_group_member%' THEN
    RAISE EXCEPTION 'profilo SELECT policy verification failed';
  END IF;

  IF has_function_privilege('anon', 'public.expire_group_periods()'::regprocedure, 'EXECUTE')
    OR has_function_privilege('authenticated', 'public.expire_group_periods()'::regprocedure, 'EXECUTE') THEN
    RAISE EXCEPTION 'expire_group_periods public access verification failed';
  END IF;

  IF has_function_privilege('anon', 'public.join_group_by_code(text)'::regprocedure, 'EXECUTE')
    OR NOT has_function_privilege('authenticated', 'public.join_group_by_code(text)'::regprocedure, 'EXECUTE') THEN
    RAISE EXCEPTION 'join_group_by_code privilege verification failed';
  END IF;

  SELECT pg_get_functiondef(oid), proconfig
  INTO v_definition, v_config
  FROM pg_proc
  WHERE oid = 'public.join_group_by_code(text)'::regprocedure;

  IF v_definition NOT LIKE '%FOR UPDATE%'
    OR v_definition NOT LIKE '%group_join_rate_limits%'
    OR v_definition NOT LIKE '%v_member_count >= v_max_members%'
    OR v_config IS NULL
    OR array_to_string(v_config, ',') NOT LIKE '%search_path=%' THEN
    RAISE EXCEPTION 'join_group_by_code definition verification failed';
  END IF;

  SELECT relrowsecurity
  INTO v_rls_enabled
  FROM pg_class
  WHERE oid = 'public.group_join_rate_limits'::regclass;

  IF NOT v_rls_enabled
    OR has_table_privilege('anon', 'public.group_join_rate_limits'::regclass, 'SELECT')
    OR has_table_privilege('authenticated', 'public.group_join_rate_limits'::regclass, 'SELECT') THEN
    RAISE EXCEPTION 'group_join_rate_limits protection verification failed';
  END IF;
END;
$test$;

SELECT 'security hardening verification passed' AS result;
