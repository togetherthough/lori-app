-- Check what columns reports table has and which are required
SELECT 
  column_name,
  data_type,
  is_nullable,
  column_default
FROM information_schema.columns
WHERE table_schema = 'public' 
AND table_name = 'reports'
ORDER BY ordinal_position;
