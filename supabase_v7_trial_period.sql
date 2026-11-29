-- ============================================================================
-- ServiceBook v7: 14-Day Free Trial Period for New Pharmacist Sellers
-- ============================================================================
-- This migration adds trial period support for newly approved pharmacist sellers.
-- 
-- Key features:
--   1. Pharmacists manually start their 14-day trial from the web dashboard
--   2. During trial, pharmacy is visible to customers (status='active')
--   3. Trial is a one-time benefit per seller account
--   4. Trial duration is configurable via settings table
--   5. Distinct trial banner shown in mobile app profiles
--
-- Run this in Supabase SQL Editor
-- ============================================================================

-- 1. Add trial columns to pharmacy_subscriptions
ALTER TABLE public.pharmacy_subscriptions
ADD COLUMN IF NOT EXISTS is_trial boolean NOT NULL DEFAULT false,
ADD COLUMN IF NOT EXISTS trial_start_date timestamptz,
ADD COLUMN IF NOT EXISTS trial_end_date timestamptz;

COMMENT ON COLUMN public.pharmacy_subscriptions.is_trial IS 'Indicates if this is a free trial subscription';
COMMENT ON COLUMN public.pharmacy_subscriptions.trial_start_date IS 'When the trial was activated (manually by seller)';
COMMENT ON COLUMN public.pharmacy_subscriptions.trial_end_date IS 'When the trial expires (14 days after activation)';

-- 2. Add trial tracking flag to sellers table
--    Prevents sellers from getting multiple trials even if rejected and re-approved
ALTER TABLE public.sellers
ADD COLUMN IF NOT EXISTS trial_used boolean NOT NULL DEFAULT false;

COMMENT ON COLUMN public.sellers.trial_used IS 'Whether the seller has ever used their free trial';

-- 3. Add trial duration setting (configurable from admin settings)
INSERT INTO public.settings (key, value, "group", type, description)
VALUES (
  'subscription_trial_duration_days',
  '14',
  'subscription',
  'number',
  'Number of days for the free trial period granted to newly approved pharmacist sellers'
)
ON CONFLICT (key) DO NOTHING;

-- 4. Create index for faster trial subscription lookups
CREATE INDEX IF NOT EXISTS idx_pharmacy_subscriptions_trial
ON public.pharmacy_subscriptions (pharmacy_id)
WHERE is_trial = true;

-- 5. Add helpful RLS comment (no RLS change needed — existing policies already:
--    - Allow sellers to insert their own subscription rows
--    - Allow admins full access
--    - Allow public to see active subscriptions only)

-- ============================================================================
-- Verification queries (run these after migration to confirm)
-- ============================================================================
-- 
-- -- Check columns were added:
-- SELECT column_name, data_type, is_nullable 
-- FROM information_schema.columns 
-- WHERE table_name = 'pharmacy_subscriptions' 
--   AND column_name IN ('is_trial', 'trial_start_date', 'trial_end_date');
-- 
-- -- Check trial_used column:
-- SELECT column_name, data_type, is_nullable 
-- FROM information_schema.columns 
-- WHERE table_name = 'sellers' 
--   AND column_name = 'trial_used';
-- 
-- -- Check setting was inserted:
-- SELECT * FROM public.settings WHERE key = 'subscription_trial_duration_days';
--
-- ============================================================================
