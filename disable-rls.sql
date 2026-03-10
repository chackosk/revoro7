-- ==============================================================================
-- DISABLE STRICT SECURITY & REMOVE POLICIES
-- ==============================================================================

-- 1. TURN OFF ROW LEVEL SECURITY NATIVELY
ALTER TABLE public.profiles DISABLE ROW LEVEL SECURITY;
ALTER TABLE public.subscriptions DISABLE ROW LEVEL SECURITY;
ALTER TABLE public.transactions DISABLE ROW LEVEL SECURITY;

-- 2. DROP OLD LEFTOVER POLICIES (Just in case they are stuck in the rules engine)
DROP POLICY IF EXISTS "Users can view their own profile" ON public.profiles;
DROP POLICY IF EXISTS "Users can update their own profile" ON public.profiles;

DROP POLICY IF EXISTS "Customers can view their own subscriptions" ON public.subscriptions;
DROP POLICY IF EXISTS "Customers can update their own subscriptions" ON public.subscriptions;

DROP POLICY IF EXISTS "Customers can view their own transactions" ON public.transactions;
DROP POLICY IF EXISTS "Customers can insert transactions" ON public.transactions;
DROP POLICY IF EXISTS "Customers can delete their own transactions" ON public.transactions;
DROP POLICY IF EXISTS "Customers can update their own transactions" ON public.transactions;
