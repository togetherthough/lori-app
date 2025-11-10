-- Test which URL is actually correct by checking the logs

-- Check what URL the trigger is currently using
SELECT 
  'CURRENT TRIGGER URL' as info,
  CASE 
    WHEN prosrc LIKE '%https://your-project-ref.supabase.co%' 
      THEN 'https://your-project-ref.supabase.co/functions/v1/send-proximity-notification'
    WHEN prosrc LIKE '%https://your-project-ref.supabase.co%' 
      THEN 'https://your-project-ref.supabase.co/functions/v1/send-proximity-notification'
    ELSE 'Unknown URL'
  END as current_url,
  CASE 
    WHEN prosrc LIKE '%your-project-ref%' AND prosrc NOT LIKE '%lapr%'
      THEN '✅ Looks correct (no lapr prefix)'
    WHEN prosrc LIKE '%your-project-ref%'
      THEN '❌ Has lapr prefix (likely wrong)'
    ELSE '❓ Cannot determine'
  END as url_status
FROM pg_proc
WHERE proname = 'handle_new_report_for_notification';

-- Also check the other notification function
SELECT 
  'OTHER FUNCTION URL' as info,
  CASE 
    WHEN prosrc LIKE '%https://your-project-ref.supabase.co%' 
      THEN 'Uses your-project-ref'
    WHEN prosrc LIKE '%https://your-project-ref.supabase.co%' 
      THEN 'Uses your-project-ref'
    ELSE 'Different URL'
  END as url_pattern
FROM pg_proc
WHERE proname = 'notify_users_of_nearby_report';
