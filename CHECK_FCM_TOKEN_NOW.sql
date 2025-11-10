-- Check if FCM token exists after app restart

SELECT 
  'FCM TOKEN STATUS' as info,
  au.email,
  p.id as profile_id,
  CASE 
    WHEN p.id IS NULL THEN '❌ No profile exists'
    WHEN p.fcm_token IS NULL THEN '❌ Profile exists but FCM token is NULL - RESTART APP'
    ELSE '✅ FCM token exists'
  END as status,
  LENGTH(p.fcm_token) as token_length,
  LEFT(p.fcm_token, 50) || '...' as token_preview
FROM auth.users au
LEFT JOIN profiles p ON p.id = au.id
WHERE au.email = 'your-email@example.com';

-- Check the latest test report
SELECT 
  'LATEST REPORT' as info,
  id,
  description,
  timestamp,
  NOW() - timestamp as age
FROM reports
WHERE description LIKE 'SIMPLE TEST%'
ORDER BY timestamp DESC
LIMIT 1;

-- Check Edge Function logs for the latest report
SELECT 
  'TRIGGER LOGS' as info,
  created_at,
  log_message,
  metadata->>'report_id' as report_id
FROM notification_trigger_logs
WHERE created_at > NOW() - INTERVAL '5 minutes'
ORDER BY created_at DESC
LIMIT 5;
