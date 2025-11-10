-- Check the HTTP responses from the Edge Function calls
-- This shows what the Edge Function returned

SELECT 
  'HTTP RESPONSE' as info,
  id as request_id,
  created,
  status_code,
  content::text as response_body
FROM net._http_response
WHERE id IN (8, 6, 5, 4, 3)
ORDER BY id DESC;

-- Also check if there are any recent responses
SELECT 
  'RECENT HTTP RESPONSES' as info,
  id as request_id,
  created,
  status_code,
  CASE 
    WHEN status_code = 200 THEN '✅ Success'
    WHEN status_code >= 400 AND status_code < 500 THEN '❌ Client Error (400s)'
    WHEN status_code >= 500 THEN '❌ Server Error (500s)'
    ELSE '❓ Unknown'
  END as status_category,
  LEFT(content::text, 200) as response_preview
FROM net._http_response
ORDER BY created DESC
LIMIT 10;
