-- Check if user 5a290c35-c461-4341-bf10-02e5d64bfb50 has a profile

-- 1. Check auth.users (should exist)
SELECT 
  'AUTH USER' as info,
  id,
  email,
  created_at
FROM auth.users
WHERE id = '5a290c35-c461-4341-bf10-02e5d64bfb50';

-- 2. Check if profile exists
SELECT 
  'PROFILE EXISTS?' as info,
  COUNT(*) as profile_count,
  CASE 
    WHEN COUNT(*) > 0 THEN '✅ Profile exists'
    ELSE '❌ NO PROFILE - This is the problem!'
  END as status
FROM profiles
WHERE id = '5a290c35-c461-4341-bf10-02e5d64bfb50';

-- 3. Check email match
SELECT 
  'YOUR EMAIL MATCH' as info,
  au.email,
  au.id as auth_user_id,
  p.id as profile_id,
  CASE 
    WHEN p.id IS NOT NULL THEN '✅ Has profile'
    ELSE '❌ Missing profile'
  END as status
FROM auth.users au
LEFT JOIN profiles p ON p.id = au.id
WHERE au.email = 'your-email@example.com';

-- 4. Check whose favourite place this is
SELECT 
  'FAVOURITE PLACE OWNER' as info,
  fp.id as place_id,
  fp.name,
  fp.user_id,
  au.email as owner_email
FROM favourite_places fp
JOIN auth.users au ON au.id = fp.user_id
WHERE fp.id = '1eddc0d8-b393-42c1-90c6-e918fd91fd96';
