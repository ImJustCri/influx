DO $test$
DECLARE
  v_qual text;
  v_with_check text;
  v_definition text;
  v_config text[];
  v_security_definer boolean;
BEGIN
  SELECT pg_get_functiondef(oid), proconfig, prosecdef
  INTO v_definition, v_config, v_security_definer
  FROM pg_proc
  WHERE oid = 'app_private.is_group_owner(uuid)'::regprocedure;

  IF NOT v_security_definer
    OR v_config IS NULL
    OR array_to_string(v_config, ',') NOT LIKE '%search_path=%'
    OR NOT has_function_privilege('authenticated', 'app_private.is_group_owner(uuid)'::regprocedure, 'EXECUTE')
    OR has_function_privilege('anon', 'app_private.is_group_owner(uuid)'::regprocedure, 'EXECUTE') THEN
    RAISE EXCEPTION 'group owner helper verification failed';
  END IF;

  SELECT qual, with_check INTO v_qual, v_with_check
  FROM pg_policies
  WHERE schemaname = 'public'
    AND tablename = 'profile_group'
    AND policyname = 'Group admins can change roles'
    AND cmd = 'UPDATE';

  IF v_qual NOT LIKE '%app_private.is_group_admin%'
    OR v_with_check NOT LIKE '%app_private.is_group_admin%'
    OR v_with_check NOT LIKE '%member%'
    OR v_with_check NOT LIKE '%user%'
    OR v_qual LIKE '%pg_admin%'
    OR v_with_check LIKE '%pg_admin%' THEN
    RAISE EXCEPTION 'admin role policy verification failed';
  END IF;

  SELECT qual, with_check INTO v_qual, v_with_check
  FROM pg_policies
  WHERE schemaname = 'public'
    AND tablename = 'profile_group'
    AND policyname = 'Group owner updates member role'
    AND cmd = 'UPDATE';

  IF v_qual NOT LIKE '%app_private.is_group_owner%'
    OR v_with_check NOT LIKE '%app_private.is_group_owner%'
    OR v_with_check NOT LIKE '%member%'
    OR v_with_check NOT LIKE '%user%' THEN
    RAISE EXCEPTION 'owner role policy verification failed';
  END IF;

  SELECT qual INTO v_qual
  FROM pg_policies
  WHERE schemaname = 'public'
    AND tablename = 'profile_group'
    AND policyname = 'Group admins can remove members'
    AND cmd = 'DELETE';

  IF v_qual NOT LIKE '%app_private.is_group_admin%' OR v_qual LIKE '%pg_admin%' THEN
    RAISE EXCEPTION 'admin delete policy verification failed';
  END IF;

  SELECT qual INTO v_qual
  FROM pg_policies
  WHERE schemaname = 'public'
    AND tablename = 'profile_group'
    AND policyname = 'Group owner can remove members'
    AND cmd = 'DELETE';

  IF v_qual NOT LIKE '%app_private.is_group_owner%' THEN
    RAISE EXCEPTION 'owner delete policy verification failed';
  END IF;

  IF EXISTS (
    SELECT 1
    FROM pg_policies
    WHERE schemaname = 'public'
      AND tablename = 'profile_group'
      AND (qual LIKE '%pg_admin%' OR with_check LIKE '%pg_admin%')
  ) THEN
    RAISE EXCEPTION 'self-referential policy remains';
  END IF;
END;
$test$;

SELECT 'role policy fix verification passed' AS result;
