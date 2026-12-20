DROP POLICY IF EXISTS "Group admins can change roles" ON public.profile_group;
DROP POLICY IF EXISTS "Group owner updates member role" ON public.profile_group;
DROP POLICY IF EXISTS "Group admins can remove members" ON public.profile_group;
DROP POLICY IF EXISTS "Group owner can remove members" ON public.profile_group;

CREATE POLICY "Group admins can change roles"
ON public.profile_group
FOR UPDATE
TO authenticated
USING (
  EXISTS (
    SELECT 1
    FROM profile_group pg_admin
    WHERE pg_admin.group_id = profile_group.group_id
      AND pg_admin.profile_id = auth.uid()
      AND pg_admin.role = 'admin'::text
  )
  AND role <> 'admin'::text
)
WITH CHECK (role = ANY (ARRAY['admin'::text, 'member'::text]));

CREATE POLICY "Group owner updates member role"
ON public.profile_group
FOR UPDATE
TO authenticated
USING (
  EXISTS (
    SELECT 1
    FROM "group" g
    WHERE g.id = profile_group.group_id
      AND g.created_by = auth.uid()
  )
)
WITH CHECK (
  EXISTS (
    SELECT 1
    FROM "group" g
    WHERE g.id = profile_group.group_id
      AND g.created_by = auth.uid()
  )
);

CREATE POLICY "Group admins can remove members"
ON public.profile_group
FOR DELETE
TO authenticated
USING (
  EXISTS (
    SELECT 1
    FROM profile_group pg_admin
    WHERE pg_admin.group_id = profile_group.group_id
      AND pg_admin.profile_id = auth.uid()
      AND pg_admin.role = 'admin'::text
  )
  AND role <> 'admin'::text
);

CREATE POLICY "Group owner can remove members"
ON public.profile_group
FOR DELETE
TO authenticated
USING (
  EXISTS (
    SELECT 1
    FROM "group" g
    WHERE g.id = profile_group.group_id
      AND g.created_by = auth.uid()
  )
);

DROP FUNCTION IF EXISTS app_private.is_group_owner(uuid);

DO $rollback$
BEGIN
  IF to_regclass('supabase_migrations.schema_migrations') IS NOT NULL THEN
    DELETE FROM supabase_migrations.schema_migrations
    WHERE name = '20261220185511_fix_profile_group_role_policies';
  END IF;
END;
$rollback$;
