-- ==============================================================================
-- SCHEMA MIGRATION: REMOVE PIN
-- ==============================================================================

-- Remove the "pin" column from the profiles table
ALTER TABLE public.profiles
DROP COLUMN IF EXISTS pin;

-- Update the trigger function to not attempt to map the pin field
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS trigger AS $$
BEGIN
  INSERT INTO public.profiles (id, full_name, email, mobile, company_name, expected_transactions)
  VALUES (
    new.id, 
    new.raw_user_meta_data->>'full_name', 
    new.email, 
    new.raw_user_meta_data->>'mobile',
    new.raw_user_meta_data->>'company_name',
    new.raw_user_meta_data->>'expected_transactions'
  );
  RETURN new;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;
