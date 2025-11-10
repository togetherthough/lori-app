-- Check if pgnet extension is properly enabled
SELECT 
  'EXTENSIONS' as check_type,
  extname as extension_name,
  extversion as version
FROM pg_extension
WHERE extname IN ('http', 'pg_net');

-- Check if net schema exists
SELECT 
  'NET SCHEMA' as check_type,
  schema_name
FROM information_schema.schemata
WHERE schema_name = 'net';

-- Check permissions on net.http_post
SELECT 
  'PERMISSIONS' as check_type,
  has_function_privilege('net.http_post(text,jsonb,jsonb,jsonb,integer)', 'execute') as can_execute_http_post;

-- Try a simple test HTTP call
DO $$
DECLARE
  result bigint;
BEGIN
  -- Try calling a simple HTTP endpoint
  SELECT net.http_post(
    url := 'https://httpbin.org/post',
    body := '{"test": "value"}'::jsonb
  ) INTO result;
  
  RAISE NOTICE 'HTTP POST test successful. Request ID: %', result;
EXCEPTION
  WHEN OTHERS THEN
    RAISE NOTICE 'HTTP POST test FAILED: %', SQLERRM;
END $$;
