-- STEP 1: Verify Tables Exist
-- Run this in: Supabase Dashboard > SQL Editor

-- Check profiles table (should exist)
SELECT 
  table_name,
  CASE 
    WHEN table_name = 'profiles' THEN '✓ CORRECT - profiles table exists'
    WHEN table_name = 'user_profiles' THEN '✗ WRONG - still using user_profiles (needs rename)'
  END as status
FROM information_schema.tables 
WHERE table_schema = 'public' 
AND table_name IN ('profiles', 'user_profiles');

-- Expected: One row showing 'profiles' with '✓ CORRECT'
