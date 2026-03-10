-- ==============================================================================
-- CUSTOMER PROVIDERS UPDATE 
-- Run this in Supabase SQL Editor to link providers with products
-- ==============================================================================

-- 1. Add product_id column to customer_providers table
ALTER TABLE public.customer_providers
  ADD COLUMN IF NOT EXISTS product_id UUID REFERENCES public.products(id) ON DELETE SET NULL;

-- 2. Link existing provider data to the specific product ID requested
UPDATE public.customer_providers
SET product_id = 'a13d2523-ccce-44a2-b6cc-fb411688f3ae'
WHERE product_id IS NULL;

-- 3. Update the unique constraint on customer_providers to include product_id so that a customer 
--    can link the same provider to different products if needed.
--    (Optional, but recommended if providers are product-specific)
-- ALTER TABLE public.customer_providers DROP CONSTRAINT IF EXISTS customer_providers_customer_id_provider_id_key;
-- ALTER TABLE public.customer_providers ADD CONSTRAINT customer_providers_unique_subscription UNIQUE (customer_id, provider_id, product_id);
