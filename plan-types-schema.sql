-- ==============================================================================
-- PLAN TYPES SCHEMA UPDATE
-- Run this in Supabase SQL Editor to add plan type support
-- ==============================================================================

-- 1. Add plan_type, yearly_subscription_fee, and api_flag to products table
ALTER TABLE public.products
  ADD COLUMN IF NOT EXISTS plan_type TEXT DEFAULT 'pay-as-you-go',
  ADD COLUMN IF NOT EXISTS yearly_subscription_fee NUMERIC(10,2) NOT NULL DEFAULT 0,
  ADD COLUMN IF NOT EXISTS api_flag BOOLEAN NOT NULL DEFAULT false;

-- 2. Allow NULL on per_transaction_rate (yearly subscriptions don't need a per-txn rate)
ALTER TABLE public.products
  ALTER COLUMN per_transaction_rate DROP NOT NULL,
  ALTER COLUMN per_transaction_rate SET DEFAULT 0;

-- 3. Backfill any NULL values so all products have numeric defaults
UPDATE public.products SET per_transaction_rate = 0 WHERE per_transaction_rate IS NULL;
UPDATE public.products SET yearly_subscription_fee = 0 WHERE yearly_subscription_fee IS NULL;

-- 4. Add plan_type column to subscriptions table for clarity
ALTER TABLE public.subscriptions
  ADD COLUMN IF NOT EXISTS plan_type TEXT DEFAULT 'pay-as-you-go';

-- Note: plan_type is now chosen at SUBSCRIPTION time (Buy Plan screen).
-- Products store BOTH rates — per_transaction_rate (pay-as-you-go)
-- and yearly_subscription_fee (yearly subscription).
-- For renewals, end_date = MAX(current end_date, today) + 1 year

