DROP POLICY IF EXISTS "Users and group admins can update expenses" ON public.expense;
CREATE POLICY "Users and group admins can update expenses"
ON public.expense
FOR UPDATE
TO authenticated
USING (
  profile_id = (SELECT auth.uid())
  OR (
    group_id IS NOT NULL
    AND app_private.is_group_admin(group_id)
  )
)
WITH CHECK (
  (
    profile_id = (SELECT auth.uid())
    OR (
      group_id IS NOT NULL
      AND app_private.is_group_admin(group_id)
    )
  )
  AND (
    group_id IS NULL
    OR app_private.is_group_member(group_id)
  )
);
