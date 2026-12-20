CREATE OR REPLACE FUNCTION app_private.is_group_owner(p_group_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $function$
  SELECT EXISTS (
    SELECT 1
    FROM public."group" AS desired_group
    WHERE desired_group.id = p_group_id
      AND desired_group.created_by = (SELECT auth.uid())
  );
$function$;

REVOKE ALL ON FUNCTION app_private.is_group_owner(uuid) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION app_private.is_group_owner(uuid) TO authenticated;

DROP POLICY IF EXISTS "Group admins can change roles" ON public.profile_group;
CREATE POLICY "Group admins can change roles"
ON public.profile_group
FOR UPDATE
TO authenticated
USING (
  app_private.is_group_admin(group_id)
  AND role <> 'admin'
)
WITH CHECK (
  app_private.is_group_admin(group_id)
  AND role IN ('admin', 'member', 'user')
);

DROP POLICY IF EXISTS "Group owner updates member role" ON public.profile_group;
CREATE POLICY "Group owner updates member role"
ON public.profile_group
FOR UPDATE
TO authenticated
USING (app_private.is_group_owner(group_id))
WITH CHECK (
  app_private.is_group_owner(group_id)
  AND role IN ('admin', 'member', 'user')
);

DROP POLICY IF EXISTS "Group admins can remove members" ON public.profile_group;
CREATE POLICY "Group admins can remove members"
ON public.profile_group
FOR DELETE
TO authenticated
USING (
  app_private.is_group_admin(group_id)
  AND role <> 'admin'
);

DROP POLICY IF EXISTS "Group owner can remove members" ON public.profile_group;
CREATE POLICY "Group owner can remove members"
ON public.profile_group
FOR DELETE
TO authenticated
USING (app_private.is_group_owner(group_id));
