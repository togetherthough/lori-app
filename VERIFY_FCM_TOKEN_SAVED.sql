-- Verify FCM token was saved after app restart
SELECT 
  au.email,
  p.fcm_token IS NOT NULL as has_token,
  CASE 
    WHEN p.fcm_token IS NULL THEN '❌ Token still NULL - restart app again and wait longer'
    ELSE '✅ Token exists - ready to test!'
  END as status,
  LENGTH(p.fcm_token) as token_length
FROM auth.users au
JOIN profiles p ON p.id = au.id
WHERE au.email = 'your-email@example.com';
