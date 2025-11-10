-- Simple check if the trigger function has the fix
SELECT 
  CASE 
    WHEN prosrc LIKE '%ST_AsText%' THEN '✅ FIXED - Function contains ST_AsText'
    ELSE '❌ NOT FIXED - Function still uses old code'
  END as status
FROM pg_proc
WHERE proname = 'handle_new_report_for_notification';
