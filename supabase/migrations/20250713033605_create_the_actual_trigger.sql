-- Drop the trigger if it exists to ensure a clean slate
DROP TRIGGER IF EXISTS on_new_report_created ON public.reports;

-- Create the trigger that executes the handle_new_report function after a new report is inserted
CREATE TRIGGER on_new_report_created
  AFTER INSERT ON public.reports
  FOR EACH ROW EXECUTE PROCEDURE public.handle_new_report();
