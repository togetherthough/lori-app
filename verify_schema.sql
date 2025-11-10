-- Check if profiles table exists (should be 'profiles', not 'user_profiles')
SELECT 
  CASE 
    WHEN EXISTS (SELECT FROM information_schema.tables WHERE table_schema = 'public' AND table_name = 'profiles')
    THEN 'profiles table EXISTS ✓'
    ELSE 'profiles table MISSING ✗'
  END as profiles_check,
  CASE 
    WHEN EXISTS (SELECT FROM information_schema.tables WHERE table_schema = 'public' AND table_name = 'user_profiles')
    THEN 'user_profiles table still EXISTS (should be renamed)'
    ELSE 'user_profiles does not exist ✓'
  END as user_profiles_check;

-- Check favourite_places columns
SELECT column_name, data_type 
FROM information_schema.columns
WHERE table_schema = 'public' AND table_name = 'favourite_places'
ORDER BY ordinal_position;
