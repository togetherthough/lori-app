-- Check ALL triggers on the reports table
SELECT 
  tgname as trigger_name,
  CASE tgtype::integer & 1
    WHEN 1 THEN 'ROW'
    ELSE 'STATEMENT'
  END as trigger_level,
  CASE tgtype::integer & 66
    WHEN 2 THEN 'BEFORE'
    WHEN 64 THEN 'INSTEAD OF'
    ELSE 'AFTER'
  END as trigger_timing,
  CASE 
    WHEN tgtype::integer & 4 > 0 THEN 'INSERT'
    WHEN tgtype::integer & 8 > 0 THEN 'DELETE'
    WHEN tgtype::integer & 16 > 0 THEN 'UPDATE'
    ELSE 'UNKNOWN'
  END as trigger_event,
  pg_get_triggerdef(oid) as full_definition
FROM pg_trigger
WHERE tgrelid = 'reports'::regclass
AND tgisinternal = false
ORDER BY tgname;
