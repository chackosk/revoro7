-- Migration script to add transaction count and subscription date tracking to existing linked providers

ALTER TABLE public.customer_providers
  ADD COLUMN IF NOT EXISTS transactions_count INTEGER DEFAULT 0,
  ADD COLUMN IF NOT EXISTS subscribed_date TIMESTAMP WITH TIME ZONE DEFAULT NOW();

-- Set current timestamps for pre-existing linked providers
UPDATE public.customer_providers 
  SET subscribed_date = NOW() 
WHERE subscribed_date IS NULL;
