-- ==============================================================================
-- SUPABASE FULL DATABASE SCHEMA
-- Distinct Infotech Solutions - Customer Subscription & Transaction Management
-- Run this in: Supabase Dashboard → SQL Editor → New Query
-- ==============================================================================


-- ==============================================================================
-- SECTION 0: CLEANUP (Drop everything in correct dependency order)
-- ==============================================================================

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
DROP FUNCTION IF EXISTS public.handle_new_user CASCADE;

DROP TABLE IF EXISTS public.transactions   CASCADE;
DROP TABLE IF EXISTS public.subscriptions  CASCADE;
DROP TABLE IF EXISTS public.products       CASCADE;
DROP TABLE IF EXISTS public.profiles       CASCADE;


DROP VIEW  IF EXISTS public.v_users_full;


-- ==============================================================================
-- SECTION 1: IP ALLOCATIONS TABLE
-- Tracks the IPs allocated per country.
-- ==============================================================================

CREATE TABLE public.ip_allocations (
  id                      UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  country                 VARCHAR(2) NOT NULL,
  ip_no                   VARCHAR(45) NOT NULL,
  allocated               BOOLEAN DEFAULT FALSE,
  created_at              TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc', now()) NOT NULL
);

-- ==============================================================================
-- SECTION 2: PROFILES TABLE
-- Mirrors auth.users with business-level fields.
-- Automatically populated via trigger when a new user signs up.
-- ==============================================================================

CREATE TABLE public.profiles (
  id                      UUID REFERENCES auth.users(id) ON DELETE CASCADE PRIMARY KEY,
  full_name               TEXT NOT NULL,
  company_name            TEXT,
  email                   TEXT UNIQUE NOT NULL,
  mobile                  TEXT NOT NULL,
  expected_transactions   TEXT,
  country                 VARCHAR(2),
  ip_no                   VARCHAR(45),
  is_mobile_verified      BOOLEAN DEFAULT FALSE,
  is_email_verified       BOOLEAN DEFAULT FALSE,
  created_at              TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc', now()) NOT NULL,
  updated_at              TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc', now()) NOT NULL
);


-- ==============================================================================
-- SECTION 1a: TRIGGER — Auto-create profile on new user signup
-- ==============================================================================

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
    ELSE
      RAISE EXCEPTION 'No IP could be allocated for your Zone';
    END IF;
  ELSE
    RAISE EXCEPTION 'No IP could be allocated for your Zone';
  END IF;

  INSERT INTO public.profiles (
    id, full_name, email, mobile, company_name, expected_transactions, country, ip_no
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

CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE PROCEDURE public.handle_new_user();


-- ==============================================================================
-- SECTION 2: PRODUCTS TABLE
-- Holds the purchasable API products / services.
-- ==============================================================================

CREATE TABLE public.products (
  id                   UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  name                 TEXT NOT NULL UNIQUE,
  description          TEXT,
  is_active            BOOLEAN DEFAULT TRUE,
  per_transaction_rate DECIMAL(10, 2) DEFAULT 0.50 NOT NULL,
  created_at           TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc', now()) NOT NULL
);

-- Seed default products
INSERT INTO public.products (name, description, per_transaction_rate) VALUES
  ('Identity Auth Engine',    'Secure user authentication service, MFA and SSO', 0.25),
  ('Database API Layer',      'Raw isolated database query exposure', 0.15),
  ('Analytics Data Pipeline', 'Event streaming and metric aggregator', 0.05),
  ('Revero7 Core API',      'Full suite of general business logic', 0.50)
ON CONFLICT (name) DO NOTHING;


-- ==============================================================================
-- SECTION 3: SUBSCRIPTIONS TABLE
-- Tracks a user's active product subscriptions, limits, and expiry.
-- ==============================================================================

CREATE TABLE public.subscriptions (
  id                    UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  customer_id           UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,
  product_id            UUID REFERENCES public.products(id) ON DELETE RESTRICT,
  product_name          TEXT NOT NULL DEFAULT 'Subscription API',
  plan_name             TEXT NOT NULL,
  status                TEXT NOT NULL CHECK (status IN ('Active', 'Canceled', 'Past Due', 'Exhausted')),
  transaction_limit     INT NOT NULL DEFAULT 0,
  transactions_used     INT NOT NULL DEFAULT 0,
  payment_reference_id  TEXT,
  amount_paid           DECIMAL(10, 2),
  start_date            TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc', now()) NOT NULL,
  end_date              TIMESTAMP WITH TIME ZONE,
  created_at            TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc', now()) NOT NULL
);


-- ==============================================================================
-- SECTION 4: TRANSACTIONS TABLE
-- Logs every payment event (initial purchase + top-ups) as a separate entry.
-- ==============================================================================

CREATE TABLE public.transactions (
  id               UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  customer_id      UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,
  subscription_id  UUID REFERENCES public.subscriptions(id) ON DELETE SET NULL,
  product_id       UUID REFERENCES public.products(id) ON DELETE SET NULL,
  product_name     TEXT,
  amount           DECIMAL(10, 2) NOT NULL,
  currency         TEXT DEFAULT 'USD' NOT NULL,
  status           TEXT NOT NULL CHECK (status IN ('Success', 'Pending', 'Failed')),
  transaction_date TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc', now()) NOT NULL,
  description      TEXT
);


-- ==============================================================================
-- SECTION 5: UTILITY VIEW — v_users_full
-- Joins auth.users (system) with public.profiles (app data).
-- Use this in the SQL editor to see all users with their metadata.
-- NOTE: This view is only accessible in Supabase SQL Editor (service role).
--       It cannot be queried by frontend clients with anon/user JWT tokens.
-- ==============================================================================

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


-- ==============================================================================
-- SECTION 6: CLEANUP QUERY (Optional)
-- Run this separately to remove auth.users with no matching profile row.
-- ==============================================================================

DELETE FROM auth.users
WHERE NOT EXISTS (
SELECT 1 FROM public.profiles WHERE public.profiles.id = auth.users.id
);


-- ==============================================================================
-- END OF SCHEMA
-- ==============================================================================
