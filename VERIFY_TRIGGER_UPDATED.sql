-- Verify the trigger function was actually updated

-- Check if the function contains ST_AsText
SELECT 
  'FUNCTION CHECK' as info,
  CASE 
    WHEN prosrc LIKE '%ST_AsText%' THEN '✅ Function updated - contains ST_AsText'
    WHEN prosrc LIKE '%row_to_json%' THEN '❌ Function NOT updated - still using old code'
    ELSE '❓ Unknown state'
  END as status,
  LENGTH(prosrc) as function_length
FROM pg_proc
WHERE proname = 'handle_new_report_for_notification';

-- Show a snippet of the function code to verify
SELECT 
  'FUNCTION CODE SNIPPET' as info,
  SUBSTRING(prosrc FROM 1 FOR 300) as first_300_chars
FROM pg_proc
WHERE proname = 'handle_new_report_for_notification';

-- Check if there are any compilation errors
SELECT 
  'FUNCTION VALIDATION' as info,
  proname,
  provolatile,
  prosecdef as is_security_definer
FROM pg_proc
WHERE proname = 'handle_new_report_for_notification';
