-- Migration: Add IP Allocations and Update Profiles

-- 1. Create IP Allocations table
CREATE TABLE IF NOT EXISTS public.ip_allocations (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  country VARCHAR(2) NOT NULL,
  ip_no VARCHAR(45) NOT NULL,
  allocated BOOLEAN DEFAULT false,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc', now()) NOT NULL
);

-- 2. Add ip_no and country to profiles table
ALTER TABLE public.profiles 
ADD COLUMN IF NOT EXISTS country VARCHAR(2),
ADD COLUMN IF NOT EXISTS ip_no VARCHAR(45);

-- 3. Update the handle_new_user function to extract country and assign IP
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS trigger AS $$
DECLARE
  v_country VARCHAR(2);
  v_ip_no VARCHAR(45);
BEGIN
  v_country := new.raw_user_meta_data->>'country';

  -- Find and allocate an IP for the selected country
  IF v_country IS NOT NULL THEN
    SELECT ip_no INTO v_ip_no
    FROM public.ip_allocations
    WHERE country = v_country AND allocated = false
    ORDER BY created_at ASC
    LIMIT 1
    FOR UPDATE SKIP LOCKED;

    IF v_ip_no IS NOT NULL THEN
      UPDATE public.ip_allocations
      SET allocated = true
      WHERE ip_no = v_ip_no;
    END IF;
  END IF;

  INSERT INTO public.profiles (
    id, 
    full_name, 
    email, 
    mobile, 
    company_name, 
    expected_transactions,
    country,
    ip_no
  )
  VALUES (
    new.id,
    COALESCE(new.raw_user_meta_data->>'full_name', 'Unknown User'),
    new.email,
    COALESCE(new.raw_user_meta_data->>'mobile', ''),
    new.raw_user_meta_data->>'company_name',
    new.raw_user_meta_data->>'expected_transactions',
    v_country,
    v_ip_no
  );
  RETURN new;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 4. Re-create the v_users_full view to include the new fields
DROP VIEW IF EXISTS public.v_users_full;

CREATE OR REPLACE VIEW public.v_users_full AS
SELECT
  au.id,
  au.email                                  AS auth_email,
  au.created_at                             AS auth_created_at,
  au.last_sign_in_at,
  au.email_confirmed_at,
  au.phone,
  p.full_name,
  p.company_name,
  p.mobile,
  p.expected_transactions,
  p.country,
  p.ip_no,
  p.is_mobile_verified,
  p.is_email_verified,
  p.created_at                              AS profile_created_at
FROM auth.users au
LEFT JOIN public.profiles p ON p.id = au.id;
