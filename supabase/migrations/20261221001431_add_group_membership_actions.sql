CREATE OR REPLACE FUNCTION public.leave_group(p_group_id uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  v_user_id uuid := (SELECT auth.uid());
  v_created_by uuid;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required';
  END IF;

  SELECT desired_group.created_by
  INTO v_created_by
  FROM public."group" AS desired_group
  WHERE desired_group.id = p_group_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Group not found';
  END IF;

  IF v_created_by IS NOT DISTINCT FROM v_user_id THEN
    RAISE EXCEPTION 'Group owners must delete the group instead of leaving it';
  END IF;

  IF NOT EXISTS (
    SELECT 1
    FROM public.profile_group AS membership
    WHERE membership.group_id = p_group_id
      AND membership.profile_id = v_user_id
  ) THEN
    RAISE EXCEPTION 'Group membership not found';
  END IF;

  DELETE FROM public.profile_group AS membership
  WHERE membership.group_id = p_group_id
    AND membership.profile_id = v_user_id;

  UPDATE public."groupPeriod" AS period
  SET budget = GREATEST(0, period.budget - period."perCapitaBudget")
  WHERE period.group_id = p_group_id
    AND period."isActive" = true;
END;
$function$;

CREATE OR REPLACE FUNCTION public.delete_group_as_owner(p_group_id uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  v_user_id uuid := (SELECT auth.uid());
  v_created_by uuid;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required';
  END IF;

  SELECT desired_group.created_by
  INTO v_created_by
  FROM public."group" AS desired_group
  WHERE desired_group.id = p_group_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Group not found';
  END IF;

  IF v_created_by IS DISTINCT FROM v_user_id THEN
    RAISE EXCEPTION 'Only the group owner can delete this group';
  END IF;

  DELETE FROM public."group" AS desired_group
  WHERE desired_group.id = p_group_id;
END;
$function$;

REVOKE ALL ON FUNCTION public.leave_group(uuid) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.delete_group_as_owner(uuid) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.leave_group(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.delete_group_as_owner(uuid) TO authenticated;
