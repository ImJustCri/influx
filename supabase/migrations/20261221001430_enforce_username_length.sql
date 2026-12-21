CREATE OR REPLACE FUNCTION app_private.enforce_profile_name_length()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = ''
AS $function$
BEGIN
  IF NEW.full_name IS NOT NULL THEN
    NEW.full_name := pg_catalog.left(NEW.full_name, 14);
  END IF;
  RETURN NEW;
END;
$function$;

DROP TRIGGER IF EXISTS enforce_profile_name_length ON public.profilo;
CREATE TRIGGER enforce_profile_name_length
BEFORE INSERT OR UPDATE ON public.profilo
FOR EACH ROW
EXECUTE FUNCTION app_private.enforce_profile_name_length();

UPDATE public.profilo
SET full_name = pg_catalog.left(full_name, 14)
WHERE full_name IS NOT NULL
  AND pg_catalog.char_length(full_name) >= 15;

ALTER TABLE public.profilo
DROP CONSTRAINT IF EXISTS profilo_full_name_under_15_characters;

ALTER TABLE public.profilo
ADD CONSTRAINT profilo_full_name_under_15_characters
CHECK (full_name IS NULL OR pg_catalog.char_length(full_name) < 15);
