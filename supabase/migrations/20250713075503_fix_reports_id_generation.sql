-- This migration fixes a critical bug where the 'reports' table was not automatically generating a UUID for new rows.
-- This caused all INSERTs to fail, which is why the notification webhook was never triggered.

-- Enable the uuid-ossp extension if it's not already enabled, to get access to uuid_generate_v4()
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- Alter the 'id' column of the 'reports' table to set its default value to a newly generated UUID.
ALTER TABLE public.reports
ALTER COLUMN id SET DEFAULT uuid_generate_v4();
