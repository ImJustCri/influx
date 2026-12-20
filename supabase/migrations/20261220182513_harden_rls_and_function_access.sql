CREATE SCHEMA IF NOT EXISTS app_private;

REVOKE ALL ON SCHEMA app_private FROM PUBLIC, anon, authenticated;
GRANT USAGE ON SCHEMA app_private TO authenticated;

CREATE OR REPLACE FUNCTION app_private.is_group_member(p_group_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $function$
  SELECT EXISTS (
    SELECT 1
    FROM public.profile_group AS membership
    WHERE membership.group_id = p_group_id
      AND membership.profile_id = (SELECT auth.uid())
  );
$function$;

CREATE OR REPLACE FUNCTION app_private.is_group_admin(p_group_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $function$
  SELECT EXISTS (
    SELECT 1
    FROM public.profile_group AS membership
    WHERE membership.group_id = p_group_id
      AND membership.profile_id = (SELECT auth.uid())
      AND membership.role = 'admin'
  );
$function$;

REVOKE ALL ON FUNCTION app_private.is_group_member(uuid) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION app_private.is_group_admin(uuid) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION app_private.is_group_member(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION app_private.is_group_admin(uuid) TO authenticated;

DROP POLICY IF EXISTS "Enable insert for authenticated users only" ON public.expense;
CREATE POLICY "Enable insert for authenticated users only"
ON public.expense
FOR INSERT
TO authenticated
WITH CHECK (
  profile_id = (SELECT auth.uid())
  AND (
    group_id IS NULL
    OR app_private.is_group_member(group_id)
  )
);

DROP POLICY IF EXISTS "Group admins create period" ON public."groupPeriod";
CREATE POLICY "Group admins create period"
ON public."groupPeriod"
FOR INSERT
TO authenticated
WITH CHECK (app_private.is_group_admin(group_id));

DROP POLICY IF EXISTS "Admins can update active group periods" ON public."groupPeriod";
CREATE POLICY "Admins can update active group periods"
ON public."groupPeriod"
FOR UPDATE
TO authenticated
USING (
  "isActive" = true
  AND app_private.is_group_admin(group_id)
)
WITH CHECK (app_private.is_group_admin(group_id));

DROP POLICY IF EXISTS "Enable read access for all users" ON public.profile_group;
CREATE POLICY "Members can view group memberships"
ON public.profile_group
FOR SELECT
TO authenticated
USING (
  profile_id = (SELECT auth.uid())
  OR app_private.is_group_member(group_id)
);

DROP POLICY IF EXISTS "Enable read for authenticated users only" ON public.profilo;
CREATE POLICY "Users can view own and shared group profiles"
ON public.profilo
FOR SELECT
TO authenticated
USING (
  id = (SELECT auth.uid())
  OR EXISTS (
    SELECT 1
    FROM public.profile_group AS membership
    WHERE membership.profile_id = profilo.id
      AND app_private.is_group_member(membership.group_id)
  )
);

CREATE OR REPLACE FUNCTION public.expire_group_periods()
RETURNS void
LANGUAGE sql
SECURITY DEFINER
SET search_path = ''
AS $function$
  WITH expired_periods AS (
    UPDATE public."groupPeriod"
    SET "isActive" = false
    WHERE "isActive" = true
      AND "endDate" < pg_catalog.now()
    RETURNING group_id
  )
  UPDATE public."group" AS desired_group
  SET status = 'creation'
  WHERE desired_group.id IN (
    SELECT group_id
    FROM expired_periods
  );
$function$;

REVOKE ALL ON FUNCTION public.expire_group_periods() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.expire_group_periods() TO service_role;
