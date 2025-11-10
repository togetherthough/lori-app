-- Check if there's a trigger to auto-create profiles for new users

-- 1. Check for triggers on auth.users
SELECT 
  'AUTH.USERS TRIGGERS' as info,
  tgname as trigger_name,
  pg_get_triggerdef(oid) as trigger_definition
FROM pg_trigger
WHERE tgrelid = 'auth.users'::regclass
AND tgisinternal = false;

-- 2. Check for any function that creates profiles
SELECT 
  'PROFILE CREATION FUNCTIONS' as info,
  proname as function_name,
  prosrc as function_code
FROM pg_proc
WHERE proname LIKE '%profile%'
OR proname LIKE '%handle_new_user%'
ORDER BY proname;

-- 3. Count users with and without profiles
SELECT 
  'USERS vs PROFILES' as info,
  (SELECT COUNT(*) FROM auth.users) as total_auth_users,
  (SELECT COUNT(*) FROM profiles) as total_profiles,
  (SELECT COUNT(*) FROM auth.users au WHERE NOT EXISTS (SELECT 1 FROM profiles p WHERE p.id = au.id)) as users_without_profiles;
