-- Grant usage permissions for the pg_net schema to the postgres role.
-- This is necessary to allow the database trigger to make outbound HTTP requests.
GRANT USAGE ON SCHEMA net TO postgres;
GRANT ALL ON ALL FUNCTIONS IN SCHEMA net TO postgres;
