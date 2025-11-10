-- Fix the auto-create profile trigger to work with the renamed 'profiles' table
-- And backfill profiles for existing users who don't have one

-- 1. Update the trigger function to use 'profiles' instead of 'user_profiles'
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
  INSERT INTO public.profiles (id)
  VALUES (new.id)
  ON CONFLICT (id) DO NOTHING;
  RETURN new;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 2. Ensure the trigger exists
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- 3. Backfill profiles for existing users who don't have one
INSERT INTO public.profiles (id)
SELECT au.id
FROM auth.users au
WHERE NOT EXISTS (
  SELECT 1 FROM public.profiles p WHERE p.id = au.id
)
ON CONFLICT (id) DO NOTHING;

-- 4. Verify the fix
SELECT 
  'VERIFICATION' as status,
  (SELECT COUNT(*) FROM auth.users) as total_users,
  (SELECT COUNT(*) FROM profiles) as total_profiles,
  CASE 
    WHEN (SELECT COUNT(*) FROM auth.users) = (SELECT COUNT(*) FROM profiles)
    THEN '✅ All users have profiles!'
    ELSE '⚠️  Some users still missing profiles'
  END as result;

-- 5. Check your specific user
SELECT 
  'YOUR PROFILE' as info,
  au.email,
  p.id,
  p.fcm_token,
  CASE 
    WHEN p.id IS NOT NULL AND p.fcm_token IS NULL 
    THEN '✅ Profile exists, restart app to populate FCM token'
    WHEN p.id IS NOT NULL AND p.fcm_token IS NOT NULL
    THEN '✅ Profile and FCM token ready!'
    ELSE '❌ Profile still missing'
  END as status
FROM auth.users au
LEFT JOIN profiles p ON p.id = au.id
WHERE au.email = 'your-email@example.com';
