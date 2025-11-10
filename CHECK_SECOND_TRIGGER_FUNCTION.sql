-- Check what the second notification trigger does
SELECT 
  'SECOND TRIGGER FUNCTION' as info,
  proname as function_name,
  prosrc as function_code
FROM pg_proc
WHERE proname = 'notify_users_of_nearby_report';
