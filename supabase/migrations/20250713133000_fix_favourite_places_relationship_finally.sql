-- This migration fixes the database schema by correctly defining the foreign key
-- relationship between 'favourite_places' and 'profiles'. This was the final
-- blocking issue preventing the Edge Function from working.

ALTER TABLE public.favourite_places
ADD CONSTRAINT favourite_places_user_id_fkey
FOREIGN KEY (user_id) REFERENCES public.profiles (id)
ON DELETE CASCADE;
