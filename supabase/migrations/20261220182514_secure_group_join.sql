CREATE TABLE IF NOT EXISTS public.group_join_rate_limits (
  profile_id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  window_start timestamp with time zone NOT NULL,
  attempt_count integer NOT NULL CHECK (attempt_count > 0)
);

ALTER TABLE public.group_join_rate_limits ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE public.group_join_rate_limits FROM PUBLIC, anon, authenticated;

CREATE OR REPLACE FUNCTION public.join_group_by_code(p_code text)
RETURNS json
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  v_profile_id uuid;
  v_code text;
  v_window timestamp with time zone;
  v_attempt_count integer;
  v_group_id uuid;
  v_group_status public.group_status;
  v_max_members integer;
  v_member_count bigint;
  v_role text;
BEGIN
  SELECT auth.uid() INTO v_profile_id;

  IF v_profile_id IS NULL THEN
    RAISE EXCEPTION 'Unauthorized' USING ERRCODE = '42501';
  END IF;

  v_code := pg_catalog.btrim(p_code);

  IF v_code IS NULL OR v_code !~ '^[0-9]{6}$' THEN
    RAISE EXCEPTION 'Invalid invite code' USING ERRCODE = '22023';
  END IF;

  v_window := pg_catalog.date_trunc('minute', pg_catalog.now());

  INSERT INTO public.group_join_rate_limits AS attempts (
    profile_id,
    window_start,
    attempt_count
  )
  VALUES (v_profile_id, v_window, 1)
  ON CONFLICT (profile_id) DO UPDATE SET
    window_start = EXCLUDED.window_start,
    attempt_count = CASE
      WHEN attempts.window_start = EXCLUDED.window_start
        THEN attempts.attempt_count + 1
      ELSE 1
    END
  RETURNING attempt_count INTO v_attempt_count;

  IF v_attempt_count > 5 THEN
    RAISE EXCEPTION 'Too many join attempts' USING ERRCODE = 'P0001';
  END IF;

  SELECT
    desired_group.id,
    desired_group.status,
    desired_group.max_members
  INTO
    v_group_id,
    v_group_status,
    v_max_members
  FROM public."group" AS desired_group
  WHERE desired_group.invite_code = v_code
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Group not found' USING ERRCODE = 'P0002';
  END IF;

  SELECT membership.role
  INTO v_role
  FROM public.profile_group AS membership
  WHERE membership.group_id = v_group_id
    AND membership.profile_id = v_profile_id;

  IF FOUND THEN
    RETURN pg_catalog.json_build_object(
      'profile_id', v_profile_id,
      'group_id', v_group_id,
      'role', v_role
    );
  END IF;

  IF v_group_status <> 'creation' THEN
    RAISE EXCEPTION 'Cannot join an active group' USING ERRCODE = 'P0001';
  END IF;

  SELECT pg_catalog.count(*)
  INTO v_member_count
  FROM public.profile_group AS membership
  WHERE membership.group_id = v_group_id;

  IF v_member_count >= v_max_members THEN
    RAISE EXCEPTION 'Group has reached its member limit' USING ERRCODE = 'P0001';
  END IF;

  INSERT INTO public.profile_group (profile_id, group_id, role)
  VALUES (v_profile_id, v_group_id, 'member')
  RETURNING role INTO v_role;

  RETURN pg_catalog.json_build_object(
    'profile_id', v_profile_id,
    'group_id', v_group_id,
    'role', v_role
  );
END;
$function$;

REVOKE ALL ON FUNCTION public.join_group_by_code(text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.join_group_by_code(text) TO authenticated;
