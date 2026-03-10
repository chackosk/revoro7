-- ==============================================================================
-- PROVIDERS MANAGEMENT SCHEMA
-- ==============================================================================

DROP TABLE IF EXISTS public.customer_providers CASCADE;
DROP TABLE IF EXISTS public.providers CASCADE;

-- Master list of providers
CREATE TABLE IF NOT EXISTS public.providers (
  id SERIAL PRIMARY KEY,
  name TEXT NOT NULL UNIQUE,
  country_of_origin TEXT,
  status BOOLEAN DEFAULT TRUE,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- Customer's selected providers
CREATE TABLE IF NOT EXISTS public.customer_providers (
  id SERIAL PRIMARY KEY,
  customer_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,
  provider_id INT REFERENCES public.providers(id) ON DELETE CASCADE NOT NULL,
  country_of_origin TEXT,
  status BOOLEAN DEFAULT TRUE,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL,
  UNIQUE(customer_id, provider_id)
);

-- Note: Depending on your application's setup, you might want to enforce RLS (Row Level Security)
-- ALTER TABLE public.customer_providers ENABLE ROW LEVEL SECURITY;

-- Seed Initial Providers (Master List)
INSERT INTO public.providers (name, country_of_origin, status) VALUES
  ('Transfast', 'USA', true),
  ('Federal Bank', 'India', true),
  ('Ezremit', 'UK', true),
  ('RIA Money', 'USA', true),
  ('BDO', 'Philippines', true),
  ('Amal Express', 'UAE', true),
  ('United Bank Limited', 'Pakistan', true)
ON CONFLICT (name) DO NOTHING;
