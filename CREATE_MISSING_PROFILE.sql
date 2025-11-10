-- Create the missing profile for user 5a290c35-c461-4341-bf10-02e5d64bfb50
-- This user exists in auth.users but has no profile entry

INSERT INTO profiles (id, fcm_token)
VALUES ('5a290c35-c461-4341-bf10-02e5d64bfb50', NULL)
ON CONFLICT (id) DO NOTHING;

-- Verify it was created
SELECT 
  'PROFILE CREATED' as status,
  id,
  fcm_token,
  CASE 
    WHEN fcm_token IS NULL THEN '⚠️  Created but FCM token is NULL (restart app to populate)'
    ELSE '✅ Profile with FCM token'
  END as next_step
FROM profiles
WHERE id = '5a290c35-c461-4341-bf10-02e5d64bfb50';
