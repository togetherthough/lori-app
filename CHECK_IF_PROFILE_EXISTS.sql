-- Check if profile exists for your user
SELECT 
  'PROFILE STATUS' as info,
  COUNT(*) as profile_count,
  CASE 
    WHEN COUNT(*) = 0 THEN '❌ NO PROFILE - Run FIX_PROFILE_AUTO_CREATION.sql'
    ELSE '✅ Profile exists'
  END as status
FROM profiles
WHERE id = (SELECT id FROM auth.users WHERE email = 'your-email@example.com');

-- Show the profile details
SELECT 
  'PROFILE DETAILS' as info,
  p.id,
  p.fcm_token,
  au.email
FROM profiles p
JOIN auth.users au ON au.id = p.id
WHERE au.email = 'your-email@example.com';
