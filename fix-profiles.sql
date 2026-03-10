-- ==============================================================================
-- RESTORE MISSING PROFILES FROM AUTH.USERS 
-- ==============================================================================

-- Because the schema.sql script drops the entire public tables to rebuild them, 
-- any users registered in Supabase's hidden "auth.users" system lost their 
-- linked "public.profiles" records.

-- Run this snippet to automatically copy any existing authentication users 
-- back into your live profiles table!

INSERT INTO public.profiles (id, email, full_name, mobile, company_name)
SELECT 
    id, 
    email, 
    COALESCE(raw_user_meta_data->>'full_name', 'Restored User'), 
    COALESCE(raw_user_meta_data->>'mobile', gen_random_uuid()::text),
    raw_user_meta_data->>'company_name'
FROM auth.users
WHERE id NOT IN (SELECT id FROM public.profiles);
