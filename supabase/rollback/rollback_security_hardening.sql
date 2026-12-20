DROP POLICY IF EXISTS "Enable insert for authenticated users only" ON public.expense;
DROP POLICY IF EXISTS "Group admins create period" ON public."groupPeriod";
DROP POLICY IF EXISTS "Admins can update active group periods" ON public."groupPeriod";
DROP POLICY IF EXISTS "Members can view group memberships" ON public.profile_group;
DROP POLICY IF EXISTS "Users can view own and shared group profiles" ON public.profilo;
DROP POLICY IF EXISTS "Enable read access for all users" ON public.profile_group;
DROP POLICY IF EXISTS "Enable read for authenticated users only" ON public.profilo;

CREATE POLICY "Enable insert for authenticated users only"
ON public.expense
FOR INSERT
TO authenticated
WITH CHECK (true);

CREATE POLICY "Group admins create period"
ON public."groupPeriod"
FOR INSERT
TO authenticated
WITH CHECK (
  EXISTS (
    SELECT 1
    FROM profile_group pg
    WHERE pg.group_id = pg.group_id
      AND pg.profile_id = auth.uid()
      AND pg.role = 'admin'::text
  )
);

CREATE POLICY "Admins can update active group periods"
ON public."groupPeriod"
FOR UPDATE
TO authenticated
USING (
  EXISTS (
    SELECT 1
    FROM profile_group pg
    WHERE pg.group_id = "groupPeriod".group_id
      AND pg.profile_id = auth.uid()
      AND pg.role = 'admin'::text
  )
  AND "isActive" = true
)
WITH CHECK (
  EXISTS (
    SELECT 1
    FROM profile_group pg
    WHERE pg.group_id = pg.group_id
      AND pg.profile_id = auth.uid()
      AND pg.role = 'admin'::text
  )
);

CREATE POLICY "Enable read access for all users"
ON public.profile_group
FOR SELECT
TO authenticated
USING (true);

CREATE POLICY "Enable read for authenticated users only"
ON public.profilo
FOR SELECT
TO authenticated
USING (true);

CREATE OR REPLACE FUNCTION public.expire_group_periods()
RETURNS void
LANGUAGE sql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
  with expired_periods as (
    update public."groupPeriod"
    set "isActive" = false
    where "isActive" = true
      and "endDate" < now()
    returning group_id
  )
  update public."group" as g
  set status = 'creation'
  where g.id in (
    select group_id
    from expired_periods
  );
$function$;

REVOKE ALL ON FUNCTION public.expire_group_periods() FROM PUBLIC, anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.expire_group_periods() TO PUBLIC, anon, authenticated, service_role;

DROP FUNCTION IF EXISTS public.join_group_by_code(text);
DROP TABLE IF EXISTS public.group_join_rate_limits;
DROP FUNCTION IF EXISTS app_private.is_group_member(uuid);
DROP FUNCTION IF EXISTS app_private.is_group_admin(uuid);
DROP SCHEMA IF EXISTS app_private;
