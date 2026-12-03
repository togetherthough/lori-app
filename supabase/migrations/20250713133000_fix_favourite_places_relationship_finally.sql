-- This migration fixes the database schema by correctly defining the foreign key
-- relationship between 'favourite_places' and 'profiles'. This was the final
-- blocking issue preventing the Edge Function from working.
--
-- On a fresh database `profiles` doesn't exist yet at this point (it is renamed from
-- `user_profiles` in 20250713140000), so the change is skipped here and applied by
-- 20261203100000_fresh_install_fixes.sql instead.

DO $$
BEGIN
  IF EXISTS (
    SELECT FROM information_schema.tables
    WHERE table_schema = 'public' AND table_name = 'profiles'
  ) THEN
    ALTER TABLE public.favourite_places
    DROP CONSTRAINT IF EXISTS favourite_places_user_id_fkey;

    ALTER TABLE public.favourite_places
    ADD CONSTRAINT favourite_places_user_id_fkey
    FOREIGN KEY (user_id) REFERENCES public.profiles (id)
    ON DELETE CASCADE;
  END IF;
END $$;
