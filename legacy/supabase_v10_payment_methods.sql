-- ServiceBook v1.0.0 - Payment Methods Migration
-- Adds seller_payment_methods table for per-seller payment receiving details
-- All methods are manual receipt-upload based (no API integrations)

-- 1. Create seller_payment_methods table
CREATE TABLE IF NOT EXISTS public.seller_payment_methods (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  seller_id UUID NOT NULL REFERENCES public.sellers(id) ON DELETE CASCADE,
  method_type TEXT NOT NULL CHECK (method_type IN ('bank_transfer', 'chapa', 'telebirr', 'cbe_birr')),
  label TEXT NOT NULL DEFAULT '',
  -- Bank Transfer fields
  account_name TEXT DEFAULT '',
  account_number TEXT DEFAULT '',
  bank_name TEXT DEFAULT '',
  bank_branch TEXT DEFAULT '',
  -- Chapa fields
  chapa_email TEXT DEFAULT '',
  -- Telebirr fields
  telebirr_phone TEXT DEFAULT '',
  -- CBE Birr fields
  cbe_phone TEXT DEFAULT '',
  -- Control
  is_active BOOLEAN DEFAULT true,
  is_default BOOLEAN DEFAULT false,
  created_at TIMESTAMPTZ DEFAULT now(),
  updated_at TIMESTAMPTZ DEFAULT now()
);

-- 2. Enable RLS
ALTER TABLE public.seller_payment_methods ENABLE ROW LEVEL SECURITY;

-- 3. RLS policies
CREATE POLICY "sellers_manage_own_methods"
  ON public.seller_payment_methods
  FOR ALL
  USING (
    auth.uid() IN (SELECT user_id FROM public.sellers WHERE id = seller_id)
  );

CREATE POLICY "customers_view_active_methods"
  ON public.seller_payment_methods
  FOR SELECT
  USING (is_active = true);

-- 4. Add receipt_url column to payments table
ALTER TABLE public.payments
  ADD COLUMN IF NOT EXISTS receipt_url TEXT DEFAULT '',
  ADD COLUMN IF NOT EXISTS reviewed_by UUID REFERENCES public.profiles(id),
  ADD COLUMN IF NOT EXISTS reviewed_at TIMESTAMPTZ,
  ADD COLUMN IF NOT EXISTS rejection_reason TEXT DEFAULT '';

-- 5. Create index for faster lookups
CREATE INDEX IF NOT EXISTS idx_seller_payment_methods_seller_id ON public.seller_payment_methods(seller_id);
CREATE INDEX IF NOT EXISTS idx_seller_payment_methods_type ON public.seller_payment_methods(method_type);
CREATE INDEX IF NOT EXISTS idx_payments_receipt_url ON public.payments(receipt_url) WHERE receipt_url != '';
