-- This migration removes the old, problematic trigger-based notification system.
-- It is being replaced by a more reliable database webhook.

-- Drop the trigger from the 'reports' table.
DROP TRIGGER IF EXISTS on_new_report_created ON public.reports;

-- Drop the trigger handler function.
DROP FUNCTION IF EXISTS public.handle_new_report();

-- Drop the trigger logging table as it is no longer needed.
DROP TABLE IF EXISTS public.trigger_logs;
