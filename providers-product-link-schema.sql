-- ==============================================================================
-- Add product_id to providers table
-- Run this in Supabase SQL Editor
-- ==============================================================================

-- 1. Add product_id column to providers (links a provider to a specific product)
ALTER TABLE public.providers
  ADD COLUMN IF NOT EXISTS product_id UUID REFERENCES public.products(id) ON DELETE SET NULL;

-- 2. Create an index for faster lookups by product
CREATE INDEX IF NOT EXISTS idx_providers_product_id ON public.providers(product_id);

-- 3. Link all existing providers to the default product
UPDATE public.providers SET product_id = 'a13d2523-ccce-44a2-b6cc-fb411688f3ae' WHERE product_id IS NULL;

-- 4. Verify
SELECT p.id, p.name, p.country_of_origin, p.status, p.product_id, pr.name AS product_name
FROM public.providers p
LEFT JOIN public.products pr ON pr.id = p.product_id
ORDER BY p.name;
