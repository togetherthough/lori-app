-- COMPLETE SETUP CHECK - Run this in Supabase Dashboard > SQL Editor
-- This will show you everything in one view

-- 1. Check which profile table exists
SELECT 'TABLE CHECK' as check_type, 
  CASE 
    WHEN EXISTS (SELECT FROM information_schema.tables WHERE table_schema = 'public' AND table_name = 'profiles')
    THEN '✓ profiles table exists (CORRECT)'
    ELSE '✗ profiles table MISSING'
  END as result
UNION ALL
SELECT 'TABLE CHECK',
  CASE 
    WHEN EXISTS (SELECT FROM information_schema.tables WHERE table_schema = 'public' AND table_name = 'user_profiles')
    THEN '✗ user_profiles still exists (NEEDS RENAME)'
    ELSE '✓ user_profiles does not exist (CORRECT)'
  END;

-- 2. Check your FCM token (replace 'your-email@example.com' with your actual email)
-- First, find your user ID
SELECT 'YOUR USER ID' as check_type, au.id as result
FROM auth.users au
WHERE au.email = 'your-email@example.com'  -- CHANGE THIS TO YOUR EMAIL
LIMIT 1;

-- 3. Check if you have FCM token saved
SELECT 'FCM TOKEN CHECK' as check_type,
  CASE 
    WHEN p.fcm_token IS NOT NULL THEN '✓ FCM token exists'
    ELSE '✗ FCM token is NULL (restart app)'
  END as result
FROM profiles p
JOIN auth.users au ON au.id = p.id
WHERE au.email = 'your-email@example.com'  -- CHANGE THIS TO YOUR EMAIL
LIMIT 1;

-- 4. Check favourite_places columns
SELECT 'COLUMN CHECK' as check_type,
  CASE 
    WHEN EXISTS (
      SELECT FROM information_schema.columns 
      WHERE table_name = 'favourite_places' 
      AND column_name = 'latitude'
    )
    THEN '✓ latitude column exists'
    ELSE '✗ latitude column MISSING'
  END as result
UNION ALL
SELECT 'COLUMN CHECK',
  CASE 
    WHEN EXISTS (
      SELECT FROM information_schema.columns 
      WHERE table_name = 'favourite_places' 
      AND column_name = 'longitude'
    )
    THEN '✓ longitude column exists'
    ELSE '✗ longitude column MISSING'
  END;

-- 5. Check your favourite places
SELECT 'FAVOURITE PLACES' as check_type, 
  COALESCE(COUNT(*)::text, '0') || ' favourite places found' as result
FROM favourite_places fp
JOIN auth.users au ON au.id = fp.user_id
WHERE au.email = 'your-email@example.com';  -- CHANGE THIS TO YOUR EMAIL

-- 6. Show your favourite places with coordinates
SELECT 
  'YOUR PLACES' as info,
  fp.name,
  fp.latitude,
  fp.longitude,
  CASE 
    WHEN fp.latitude IS NOT NULL AND fp.longitude IS NOT NULL 
    THEN '✓ Has coordinates'
    ELSE '✗ Missing coordinates'
  END as status
FROM favourite_places fp
JOIN auth.users au ON au.id = fp.user_id
WHERE au.email = 'your-email@example.com';  -- CHANGE THIS TO YOUR EMAIL

-- 7. Check trigger exists
SELECT 'TRIGGER CHECK' as check_type,
  CASE 
    WHEN COUNT(*) > 0 THEN '✓ Notification trigger exists'
    ELSE '✗ Trigger MISSING'
  END as result
FROM pg_trigger 
WHERE tgname LIKE '%notification%';

-- 8. Recent trigger logs (if any)
SELECT 'RECENT LOGS' as info, created_at, log_message
FROM notification_trigger_logs 
ORDER BY created_at DESC 
LIMIT 5;
