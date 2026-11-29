-- ============================================================================
-- ServiceBook v8: Three Subscription Plans (Monthly, Quarterly, Yearly)
-- ============================================================================
-- This migration replaces the hardcoded 2-plan system with a proper
-- subscription_plans table supporting 3 configurable plans.
--
-- Key changes:
--   1. New subscription_plans table (configurable by admin)
--   2. 3 default plans: Monthly (30d), Quarterly (90d), Yearly (365d)
--   3. Public read policy so the landing page can display plans
--   4. Admin gets full CRUD access
--   5. Existing pharmacy_subscriptions continue working as-is
--      (subscription_type text column handles 'monthly', 'quarterly', 'yearly')
--
-- Run this in Supabase SQL Editor
-- ============================================================================

-- 1. Create subscription_plans table
CREATE TABLE IF NOT EXISTS public.subscription_plans (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    type text NOT NULL,
    label text NOT NULL,
    price numeric NOT NULL,
    currency text NOT NULL DEFAULT 'ETB',
    duration_days integer NOT NULL,
    featured_slots integer NOT NULL DEFAULT 5,
    features jsonb NOT NULL DEFAULT '[]'::jsonb,
    is_active boolean NOT NULL DEFAULT true,
    sort_order integer NOT NULL DEFAULT 0,
    created_at timestamptz NOT NULL DEFAULT now(),
    updated_at timestamptz NOT NULL DEFAULT now(),
    CONSTRAINT subscription_plans_pkey PRIMARY KEY (id),
    CONSTRAINT subscription_plans_type_key UNIQUE (type)
);

COMMENT ON TABLE public.subscription_plans IS 'Configurable subscription plans for pharmacy sellers';
COMMENT ON COLUMN public.subscription_plans.type IS 'Plan type identifier: monthly, quarterly, yearly';
COMMENT ON COLUMN public.subscription_plans.label IS 'Display name for the plan';
COMMENT ON COLUMN public.subscription_plans.price IS 'Price in the specified currency';
COMMENT ON COLUMN public.subscription_plans.currency IS 'Currency code (default: ETB)';
COMMENT ON COLUMN public.subscription_plans.duration_days IS 'Subscription duration in days';
COMMENT ON COLUMN public.subscription_plans.featured_slots IS 'Number of featured product slots included';
COMMENT ON COLUMN public.subscription_plans.features IS 'JSON array of feature descriptions';
COMMENT ON COLUMN public.subscription_plans.is_active IS 'Whether this plan is currently available';
COMMENT ON COLUMN public.subscription_plans.sort_order IS 'Display order (ascending)';

-- 2. Seed the 3 default plans
INSERT INTO public.subscription_plans (type, label, price, currency, duration_days, featured_slots, features, sort_order)
VALUES
    ('monthly',  'Monthly Plan',  500,  'ETB', 30,  5,  '["Full platform access","Unlimited products","Featured products: 5/month","Priority support"]'::jsonb,  1),
    ('quarterly','Quarterly Plan', 1350, 'ETB', 90,  7,  '["Full platform access","Unlimited products","Featured products: 7/month","Priority support","Advanced analytics"]'::jsonb,  2),
    ('yearly',   'Yearly Plan',   5000, 'ETB', 365, 10,  '["Full platform access","Unlimited products","Featured products: 10/month","Dedicated account manager","Advanced analytics","2 months FREE"]'::jsonb,  3)
ON CONFLICT (type) DO NOTHING;

-- 3. Enable Row Level Security
ALTER TABLE public.subscription_plans ENABLE ROW LEVEL SECURITY;

-- 4. Public read policy — anyone can view active plans (for landing page, mobile app, etc.)
CREATE POLICY subscription_plans_public_select ON public.subscription_plans
    FOR SELECT
    USING (is_active = true);

-- 5. Admin full access policy (uses profiles.role = 'admin')
CREATE POLICY subscription_plans_admin_all ON public.subscription_plans
    FOR ALL
    USING (public.is_admin())
    WITH CHECK (public.is_admin());

-- 6. Create indexes
CREATE INDEX IF NOT EXISTS idx_subscription_plans_active ON public.subscription_plans (is_active) WHERE is_active = true;
CREATE INDEX IF NOT EXISTS idx_subscription_plans_sort ON public.subscription_plans (sort_order);

-- ============================================================================
-- Verification queries (run these after migration to confirm)
-- ============================================================================
--
-- -- Check table exists:
-- SELECT column_name, data_type FROM information_schema.columns
-- WHERE table_name = 'subscription_plans';
--
-- -- Check seeded plans:
-- SELECT type, label, price, duration_days, featured_slots FROM public.subscription_plans ORDER BY sort_order;
--
-- -- Check RLS policies:
-- SELECT policyname, permissive, roles, cmd AS command
-- FROM pg_policies WHERE tablename = 'subscription_plans';
--
-- ============================================================================
