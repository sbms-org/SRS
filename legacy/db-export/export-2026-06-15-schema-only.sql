-- ============================================================================
-- ServiceBook Live Database Schema — Exported 2026-06-15
-- Source: Generated from live Supabase PostgreSQL 17.6
-- ============================================================================

CREATE TYPE public.discount_type AS ENUM ('percentage', 'fixed');
CREATE TYPE public.promotion_status AS ENUM ('draft', 'active', 'ended', 'cancelled');

CREATE TABLE public.addresses (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL,
  full_name text NOT NULL,
  phone_number text NOT NULL,
  address_line1 text NOT NULL,
  address_line2 text,
  city text NOT NULL,
  state text,
  postal_code text,
  country text NOT NULL DEFAULT 'Ethiopia'::text,
  is_default boolean NOT NULL DEFAULT false,
  type text NOT NULL DEFAULT 'shipping'::text,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT addresses_pkey PRIMARY KEY (id),
  CONSTRAINT addresses_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id)
);

CREATE TABLE public.analytics (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  seller_id uuid NOT NULL,
  type text NOT NULL,
  amount numeric(10, 2) NOT NULL DEFAULT 0.00,
  order_id uuid NOT NULL,
  date date NOT NULL DEFAULT now(),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT analytics_pkey PRIMARY KEY (id),
  CONSTRAINT analytics_order_id_fkey FOREIGN KEY (order_id) REFERENCES public.orders(id),
  CONSTRAINT analytics_seller_id_fkey FOREIGN KEY (seller_id) REFERENCES public.sellers(id)
);

CREATE TABLE public.banners (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  title text NOT NULL,
  image_url text NOT NULL,
  link_url text,
  sort_order integer NOT NULL DEFAULT 0,
  is_active boolean NOT NULL DEFAULT true,
  position text NOT NULL DEFAULT 'home_main'::text,
  start_date date,
  end_date date,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  link_type text DEFAULT 'url'::text,
  promotion_id uuid,
  CONSTRAINT banners_pkey PRIMARY KEY (id),
  CONSTRAINT banners_promotion_id_fkey FOREIGN KEY (promotion_id) REFERENCES public.promotions(id)
);

CREATE TABLE public.bookmarks (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL,
  pharmacy_id uuid NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT bookmarks_pkey PRIMARY KEY (id),
  CONSTRAINT bookmarks_pharmacy_id_fkey FOREIGN KEY (pharmacy_id) REFERENCES public.sellers(id),
  CONSTRAINT bookmarks_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id)
);

CREATE TABLE public.brands (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  name text NOT NULL,
  slug text NOT NULL,
  logo text,
  description text,
  is_active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT brands_pkey PRIMARY KEY (id)
);

CREATE TABLE public.cart_items (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  cart_id uuid NOT NULL,
  product_id uuid NOT NULL,
  variant_combination_id uuid,
  quantity integer NOT NULL DEFAULT 1,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT cart_items_pkey PRIMARY KEY (id),
  CONSTRAINT cart_items_cart_id_fkey FOREIGN KEY (cart_id) REFERENCES public.carts(id),
  CONSTRAINT cart_items_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.products(id),
  CONSTRAINT cart_items_variant_combination_id_fkey FOREIGN KEY (variant_combination_id) REFERENCES public.variant_combinations(id)
);

CREATE TABLE public.carts (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT carts_pkey PRIMARY KEY (id),
  CONSTRAINT carts_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id)
);

CREATE TABLE public.categories (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  name text NOT NULL,
  description text,
  image text,
  parent_id uuid,
  sort_order integer NOT NULL DEFAULT 0,
  status text NOT NULL DEFAULT 'active'::text,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT categories_pkey PRIMARY KEY (id),
  CONSTRAINT categories_parent_id_fkey FOREIGN KEY (parent_id) REFERENCES public.categories(id)
);

CREATE TABLE public.chat_participants (
  chat_id uuid NOT NULL,
  user_id uuid NOT NULL,
  unread_count integer DEFAULT 0,
  last_read_at timestamptz DEFAULT now(),
  joined_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT chat_participants_pkey PRIMARY KEY (chat_id, user_id),
  CONSTRAINT chat_participants_chat_id_fkey FOREIGN KEY (chat_id) REFERENCES public.chats(id),
  CONSTRAINT chat_participants_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id)
);

CREATE TABLE public.chats (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  product_id uuid,
  last_message text,
  last_message_type text DEFAULT 'text'::text,
  last_message_attachment_url text,
  last_message_at timestamptz DEFAULT now(),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT chats_pkey PRIMARY KEY (id),
  CONSTRAINT chats_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.products(id)
);

CREATE TABLE public.featured_product_payments (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  product_id uuid NOT NULL,
  pharmacy_id uuid NOT NULL,
  duration_days integer NOT NULL,
  amount numeric NOT NULL,
  tx_ref text,
  status text NOT NULL DEFAULT 'pending'::text,
  payment_status text DEFAULT 'pending'::text,
  start_date timestamptz,
  end_date timestamptz,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  payment_id uuid,
  CONSTRAINT featured_product_payments_pkey PRIMARY KEY (id),
  CONSTRAINT featured_product_payments_payment_id_fkey FOREIGN KEY (payment_id) REFERENCES public.payments(id),
  CONSTRAINT featured_product_payments_pharmacy_id_fkey FOREIGN KEY (pharmacy_id) REFERENCES public.sellers(id),
  CONSTRAINT featured_product_payments_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.products(id)
);

CREATE TABLE public.loyalty_points (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL,
  points_balance integer NOT NULL DEFAULT 0,
  lifetime_points integer NOT NULL DEFAULT 0,
  tier text NOT NULL DEFAULT 'bronze'::text,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT loyalty_points_pkey PRIMARY KEY (id),
  CONSTRAINT loyalty_points_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id)
);

CREATE TABLE public.loyalty_transactions (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL,
  points integer NOT NULL,
  type text NOT NULL,
  reference_type text,
  reference_id uuid,
  description text,
  created_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT loyalty_transactions_pkey PRIMARY KEY (id),
  CONSTRAINT loyalty_transactions_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id)
);

CREATE TABLE public.messages (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  chat_id uuid NOT NULL,
  sender_id uuid NOT NULL,
  content text,
  type text NOT NULL DEFAULT 'text'::text,
  attachment_url text,
  is_read boolean NOT NULL DEFAULT false,
  read_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT messages_pkey PRIMARY KEY (id),
  CONSTRAINT messages_chat_id_fkey FOREIGN KEY (chat_id) REFERENCES public.chats(id),
  CONSTRAINT messages_sender_id_fkey FOREIGN KEY (sender_id) REFERENCES public.profiles(id)
);

CREATE TABLE public.notifications (
  id uuid NOT NULL,
  user_id uuid NOT NULL,
  type text NOT NULL DEFAULT 'system'::text,
  title text NOT NULL,
  message text NOT NULL,
  related_id uuid,
  related_type text,
  is_read boolean NOT NULL DEFAULT false,
  read_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  data jsonb,
  CONSTRAINT notifications_pkey PRIMARY KEY (id),
  CONSTRAINT notifications_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id)
);

CREATE TABLE public.offer_products (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  product_id uuid NOT NULL,
  promotion_id uuid NOT NULL,
  pharmacy_id uuid NOT NULL,
  discount_type text NOT NULL DEFAULT 'percentage'::text,
  discount_value numeric(10, 2) NOT NULL,
  original_price numeric(10, 2) NOT NULL,
  offer_price numeric(10, 2) NOT NULL,
  max_quantity integer,
  is_active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT offer_products_pkey PRIMARY KEY (id),
  CONSTRAINT offer_products_pharmacy_id_fkey FOREIGN KEY (pharmacy_id) REFERENCES public.sellers(id),
  CONSTRAINT offer_products_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.products(id),
  CONSTRAINT offer_products_promotion_id_fkey FOREIGN KEY (promotion_id) REFERENCES public.promotions(id)
);

CREATE TABLE public.order_items (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  order_id uuid NOT NULL,
  product_id uuid,
  seller_id uuid,
  variant_combination_id uuid,
  quantity integer NOT NULL,
  price_at_purchase numeric(10, 2) NOT NULL,
  status text NOT NULL DEFAULT 'pending'::text,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT order_items_pkey PRIMARY KEY (id),
  CONSTRAINT order_items_order_id_fkey FOREIGN KEY (order_id) REFERENCES public.orders(id),
  CONSTRAINT order_items_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.products(id),
  CONSTRAINT order_items_seller_id_fkey FOREIGN KEY (seller_id) REFERENCES public.sellers(id),
  CONSTRAINT order_items_variant_combination_id_fkey FOREIGN KEY (variant_combination_id) REFERENCES public.variant_combinations(id)
);

CREATE TABLE public.order_status_history (
  id uuid NOT NULL,
  order_id uuid NOT NULL,
  old_status text,
  new_status text NOT NULL,
  updated_by uuid,
  notes text,
  created_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT order_status_history_pkey PRIMARY KEY (id),
  CONSTRAINT order_status_history_order_id_fkey FOREIGN KEY (order_id) REFERENCES public.orders(id),
  CONSTRAINT order_status_history_updated_by_fkey FOREIGN KEY (updated_by) REFERENCES public.profiles(id)
);

CREATE TABLE public.orders (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  order_number text NOT NULL,
  user_id uuid,
  address_id uuid,
  shipping_address jsonb,
  subtotal numeric(10, 2) NOT NULL DEFAULT 0,
  shipping_cost numeric(10, 2) NOT NULL DEFAULT 0,
  tax_amount numeric(10, 2) NOT NULL DEFAULT 0,
  discount_amount numeric(10, 2) NOT NULL DEFAULT 0,
  total_amount numeric(10, 2) NOT NULL,
  payment_method text,
  payment_status text NOT NULL DEFAULT 'pending'::text,
  order_status text NOT NULL DEFAULT 'pending'::text,
  notes text,
  admin_notes text,
  estimated_delivery_date date,
  tracking_number text,
  carrier text,
  updated_by uuid,
  delivered_at timestamptz,
  cancelled_at timestamptz,
  cancellation_reason text,
  paid_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  prescription_url text,
  prescription_status text DEFAULT 'pending'::text,
  CONSTRAINT orders_pkey PRIMARY KEY (id),
  CONSTRAINT orders_address_id_fkey FOREIGN KEY (address_id) REFERENCES public.addresses(id),
  CONSTRAINT orders_updated_by_fkey FOREIGN KEY (updated_by) REFERENCES public.profiles(id),
  CONSTRAINT orders_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id)
);

CREATE TABLE public.payment_methods (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL,
  method_type text NOT NULL,
  phone_number text NOT NULL,
  account_holder_name text,
  is_default boolean NOT NULL DEFAULT false,
  is_active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT payment_methods_pkey PRIMARY KEY (id),
  CONSTRAINT payment_methods_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id)
);

CREATE TABLE public.payments (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  order_id uuid,
  transaction_id text,
  payment_method text,
  amount numeric(10, 2) NOT NULL,
  currency text NOT NULL DEFAULT 'ETB'::text,
  status text NOT NULL DEFAULT 'pending'::text,
  chapa_tx_ref text,
  chapa_response jsonb,
  payment_data jsonb,
  paid_at timestamptz,
  refunded_at timestamptz,
  refund_reason text,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT payments_pkey PRIMARY KEY (id),
  CONSTRAINT payments_order_id_fkey FOREIGN KEY (order_id) REFERENCES public.orders(id)
);

CREATE TABLE public.pharmacy_subscriptions (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  pharmacy_id uuid NOT NULL,
  subscription_type text NOT NULL DEFAULT 'monthly'::text,
  status text NOT NULL DEFAULT 'pending_payment'::text,
  amount numeric NOT NULL,
  subscription_start_date timestamptz,
  subscription_end_date timestamptz,
  auto_renew boolean DEFAULT false,
  renewal_count integer DEFAULT 0,
  tx_ref text,
  chapa_response jsonb,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  payment_id uuid,
  CONSTRAINT pharmacy_subscriptions_pkey PRIMARY KEY (id),
  CONSTRAINT pharmacy_subscriptions_payment_id_fkey FOREIGN KEY (payment_id) REFERENCES public.payments(id),
  CONSTRAINT pharmacy_subscriptions_pharmacy_id_fkey FOREIGN KEY (pharmacy_id) REFERENCES public.sellers(id)
);

CREATE TABLE public.products (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  seller_id uuid NOT NULL,
  category_id uuid,
  brand_id uuid,
  name text NOT NULL,
  slug text,
  sku text,
  description text,
  short_description text,
  price numeric(10, 2) NOT NULL,
  discount_price numeric(10, 2),
  discount_start timestamptz,
  discount_end timestamptz,
  cost_price numeric(10, 2),
  quantity integer NOT NULL DEFAULT 0,
  low_stock_threshold integer,
  weight numeric(8, 2),
  length numeric(8, 2),
  width numeric(8, 2),
  height numeric(8, 2),
  is_featured boolean NOT NULL DEFAULT false,
  is_boosted boolean NOT NULL DEFAULT false,
  boost_start timestamptz,
  boost_end timestamptz,
  is_published boolean NOT NULL DEFAULT true,
  approval_status text NOT NULL DEFAULT 'pending'::text,
  approved_by uuid,
  approved_at timestamptz,
  rejection_reason text,
  views integer NOT NULL DEFAULT 0,
  sold_count integer NOT NULL DEFAULT 0,
  rating numeric(3, 2) NOT NULL DEFAULT 0,
  review_count integer NOT NULL DEFAULT 0,
  images jsonb DEFAULT '[]'::jsonb,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  dosage text,
  expiry_date date,
  manufacturer text,
  prescription_required boolean NOT NULL DEFAULT false,
  CONSTRAINT products_pkey PRIMARY KEY (id),
  CONSTRAINT products_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES public.profiles(id),
  CONSTRAINT products_brand_id_fkey FOREIGN KEY (brand_id) REFERENCES public.brands(id),
  CONSTRAINT products_category_id_fkey FOREIGN KEY (category_id) REFERENCES public.categories(id),
  CONSTRAINT products_seller_id_fkey FOREIGN KEY (seller_id) REFERENCES public.sellers(id)
);

CREATE TABLE public.profiles (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  email text NOT NULL,
  first_name text,
  last_name text,
  phone text,
  role text NOT NULL DEFAULT 'customer'::text,
  profile_picture_url text,
  fcm_token text,
  is_active boolean NOT NULL DEFAULT true,
  advanced_search_unlocked boolean NOT NULL DEFAULT false,
  advanced_search_unlocked_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  privacy_conditions boolean NOT NULL DEFAULT false,
  privacy_conditions_accepted_at timestamptz,
  biometric_enabled boolean NOT NULL DEFAULT false,
  two_factor_enabled boolean NOT NULL DEFAULT false,
  sms_verification_enabled boolean NOT NULL DEFAULT false,
  email_verification_enabled boolean NOT NULL DEFAULT false,
  hide_order_history boolean NOT NULL DEFAULT false,
  data_sharing_enabled boolean NOT NULL DEFAULT false,
  location_services_enabled boolean NOT NULL DEFAULT false,
  app_lock_pin text,
  app_lock_enabled boolean NOT NULL DEFAULT false,
  app_lock_set_at timestamptz,
  notification_preferences jsonb DEFAULT '{}'::jsonb,
  CONSTRAINT profiles_pkey PRIMARY KEY (id)
);

CREATE TABLE public.promotions (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  title text NOT NULL,
  description text,
  banner_id uuid,
  status text NOT NULL DEFAULT 'draft'::text,
  start_date timestamptz NOT NULL,
  end_date timestamptz NOT NULL,
  created_by uuid,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT promotions_pkey PRIMARY KEY (id),
  CONSTRAINT promotions_banner_id_fkey FOREIGN KEY (banner_id) REFERENCES public.banners(id),
  CONSTRAINT promotions_created_by_fkey FOREIGN KEY (created_by) REFERENCES public.profiles(id)
);

CREATE TABLE public.reviews (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  product_id uuid NOT NULL,
  user_id uuid NOT NULL,
  rating integer NOT NULL,
  comment text,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  order_id uuid,
  CONSTRAINT reviews_pkey PRIMARY KEY (id),
  CONSTRAINT reviews_order_id_fkey FOREIGN KEY (order_id) REFERENCES public.orders(id),
  CONSTRAINT reviews_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.products(id),
  CONSTRAINT reviews_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id)
);

CREATE TABLE public.seller_reviews (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  seller_id uuid NOT NULL,
  user_id uuid NOT NULL,
  order_id uuid NOT NULL,
  rating integer NOT NULL,
  comment text,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT seller_reviews_pkey PRIMARY KEY (id),
  CONSTRAINT seller_reviews_order_id_fkey FOREIGN KEY (order_id) REFERENCES public.orders(id),
  CONSTRAINT seller_reviews_seller_id_fkey FOREIGN KEY (seller_id) REFERENCES public.sellers(id),
  CONSTRAINT seller_reviews_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id)
);

CREATE TABLE public.sellers (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL,
  store_name text NOT NULL,
  store_slug text NOT NULL,
  store_logo text,
  store_banner text,
  store_description text,
  business_registration text,
  business_license_url text,
  verification_doc_url text,
  pharmacist_name text,
  pharmacist_license_number text,
  pharmacy_license_number text,
  operating_hours jsonb,
  tax_id text,
  business_address text,
  business_phone text,
  business_email text,
  bank_name text,
  bank_account_name text,
  bank_account_number text,
  bank_branch_code text,
  commission_rate numeric(5, 2) NOT NULL DEFAULT 10.00,
  approval_status text NOT NULL DEFAULT 'pending'::text,
  approved_by uuid,
  approved_at timestamptz,
  rejection_reason text,
  is_featured boolean NOT NULL DEFAULT false,
  rating numeric(3, 2) NOT NULL DEFAULT 0,
  total_reviews integer NOT NULL DEFAULT 0,
  total_revenue numeric(12, 2) NOT NULL DEFAULT 0.00,
  total_orders integer NOT NULL DEFAULT 0,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  latitude double precision,
  longitude double precision,
  CONSTRAINT sellers_pkey PRIMARY KEY (id),
  CONSTRAINT sellers_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES public.profiles(id),
  CONSTRAINT sellers_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id)
);

CREATE TABLE public.settings (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  key text NOT NULL,
  value text,
  group text NOT NULL DEFAULT 'general'::text,
  type text NOT NULL DEFAULT 'string'::text,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  description text,
  CONSTRAINT settings_pkey PRIMARY KEY (id)
);

CREATE TABLE public.static_pages (
  id uuid NOT NULL,
  title text NOT NULL,
  slug text NOT NULL,
  content text NOT NULL,
  meta_title text,
  meta_description text,
  is_active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT static_pages_pkey PRIMARY KEY (id)
);

CREATE TABLE public.variant_combination_values (
  variant_combination_id uuid NOT NULL,
  variant_value_id uuid NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT variant_combination_values_pkey PRIMARY KEY (variant_combination_id, variant_value_id),
  CONSTRAINT variant_combination_values_variant_combination_id_fkey FOREIGN KEY (variant_combination_id) REFERENCES public.variant_combinations(id),
  CONSTRAINT variant_combination_values_variant_value_id_fkey FOREIGN KEY (variant_value_id) REFERENCES public.variant_values(id)
);

CREATE TABLE public.variant_combinations (
  id uuid NOT NULL,
  product_id uuid NOT NULL,
  sku text NOT NULL,
  price numeric(10, 2) NOT NULL,
  stock_quantity integer NOT NULL DEFAULT 0,
  image_url text,
  is_active boolean NOT NULL DEFAULT true,
  cart_additions integer NOT NULL DEFAULT 0,
  purchases integer NOT NULL DEFAULT 0,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT variant_combinations_pkey PRIMARY KEY (id),
  CONSTRAINT variant_combinations_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.products(id)
);

CREATE TABLE public.variant_options (
  id uuid NOT NULL,
  product_id uuid NOT NULL,
  option_name text NOT NULL,
  option_position integer NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT variant_options_pkey PRIMARY KEY (id),
  CONSTRAINT variant_options_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.products(id)
);

CREATE TABLE public.variant_values (
  id uuid NOT NULL,
  variant_option_id uuid NOT NULL,
  value_name text NOT NULL,
  value_position integer NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT variant_values_pkey PRIMARY KEY (id),
  CONSTRAINT variant_values_variant_option_id_fkey FOREIGN KEY (variant_option_id) REFERENCES public.variant_options(id)
);

CREATE TABLE public.wishlist_items (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  wishlist_id uuid NOT NULL,
  product_id uuid NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT wishlist_items_pkey PRIMARY KEY (id),
  CONSTRAINT wishlist_items_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.products(id),
  CONSTRAINT wishlist_items_wishlist_id_fkey FOREIGN KEY (wishlist_id) REFERENCES public.wishlists(id)
);

CREATE TABLE public.wishlists (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT wishlists_pkey PRIMARY KEY (id),
  CONSTRAINT wishlists_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id)
);

CREATE INDEX idx_banners_promotion ON public.banners USING btree (promotion_id);
CREATE UNIQUE INDEX bookmarks_user_pharmacy_unique ON public.bookmarks USING btree (user_id, pharmacy_id);
CREATE UNIQUE INDEX brands_slug_key ON public.brands USING btree (slug);
CREATE UNIQUE INDEX cart_items_cart_id_product_id_variant_combination_id_key ON public.cart_items USING btree (cart_id, product_id, variant_combination_id);
CREATE UNIQUE INDEX carts_user_id_key ON public.carts USING btree (user_id);
CREATE UNIQUE INDEX carts_user_id_unique ON public.carts USING btree (user_id);
CREATE INDEX idx_featured_product_payments_payment_id ON public.featured_product_payments USING btree (payment_id);
CREATE INDEX idx_featured_product_payments_pharmacy_id ON public.featured_product_payments USING btree (pharmacy_id);
CREATE INDEX idx_featured_product_payments_product_active ON public.featured_product_payments USING btree (product_id, status) WHERE (status = 'active'::text);
CREATE INDEX idx_featured_product_payments_product_id ON public.featured_product_payments USING btree (product_id);
CREATE INDEX idx_featured_product_payments_status ON public.featured_product_payments USING btree (status);
CREATE INDEX idx_featured_product_payments_tx_ref ON public.featured_product_payments USING btree (tx_ref);
CREATE UNIQUE INDEX loyalty_points_user_id_unique ON public.loyalty_points USING btree (user_id);
CREATE INDEX idx_loyalty_transactions_created ON public.loyalty_transactions USING btree (created_at DESC);
CREATE INDEX idx_loyalty_transactions_user ON public.loyalty_transactions USING btree (user_id);
CREATE INDEX notifications_user_id_idx ON public.notifications USING btree (user_id);
CREATE INDEX idx_offer_products_active ON public.offer_products USING btree (is_active);
CREATE INDEX idx_offer_products_pharmacy ON public.offer_products USING btree (pharmacy_id);
CREATE INDEX idx_offer_products_product ON public.offer_products USING btree (product_id);
CREATE INDEX idx_offer_products_promotion ON public.offer_products USING btree (promotion_id);
CREATE UNIQUE INDEX unique_product_promotion ON public.offer_products USING btree (product_id, promotion_id);
CREATE INDEX idx_orders_prescription_status ON public.orders USING btree (prescription_status);
CREATE INDEX orders_order_number_idx ON public.orders USING btree (order_number);
CREATE UNIQUE INDEX orders_order_number_key ON public.orders USING btree (order_number);
CREATE INDEX orders_user_id_idx ON public.orders USING btree (user_id);
CREATE INDEX idx_payment_methods_user ON public.payment_methods USING btree (user_id);
CREATE UNIQUE INDEX idx_payment_methods_user_default ON public.payment_methods USING btree (user_id) WHERE (is_default = true);
CREATE INDEX idx_payments_chapa_tx_ref ON public.payments USING btree (chapa_tx_ref);
CREATE UNIQUE INDEX payments_chapa_tx_ref_key ON public.payments USING btree (chapa_tx_ref);
CREATE UNIQUE INDEX payments_order_id_key ON public.payments USING btree (order_id);
CREATE UNIQUE INDEX payments_transaction_id_key ON public.payments USING btree (transaction_id);
CREATE INDEX idx_pharmacy_subscriptions_payment_id ON public.pharmacy_subscriptions USING btree (payment_id);
CREATE INDEX idx_pharmacy_subscriptions_pharmacy_active ON public.pharmacy_subscriptions USING btree (pharmacy_id, status) WHERE (status = 'active'::text);
CREATE INDEX idx_pharmacy_subscriptions_pharmacy_id ON public.pharmacy_subscriptions USING btree (pharmacy_id);
CREATE INDEX idx_pharmacy_subscriptions_status ON public.pharmacy_subscriptions USING btree (status);
CREATE INDEX idx_pharmacy_subscriptions_tx_ref ON public.pharmacy_subscriptions USING btree (tx_ref);
CREATE INDEX products_category_id_idx ON public.products USING btree (category_id);
CREATE INDEX products_name_idx ON public.products USING btree (name);
CREATE INDEX products_seller_id_idx ON public.products USING btree (seller_id);
CREATE UNIQUE INDEX products_slug_key ON public.products USING btree (slug);
CREATE UNIQUE INDEX profiles_email_key ON public.profiles USING btree (email);
CREATE UNIQUE INDEX profiles_phone_key ON public.profiles USING btree (phone);
CREATE INDEX idx_promotions_created_by ON public.promotions USING btree (created_by);
CREATE INDEX idx_promotions_dates ON public.promotions USING btree (start_date, end_date);
CREATE INDEX idx_promotions_status ON public.promotions USING btree (status);
CREATE UNIQUE INDEX reviews_product_id_user_id_key ON public.reviews USING btree (product_id, user_id);
CREATE UNIQUE INDEX one_review_per_user_per_seller ON public.seller_reviews USING btree (seller_id, user_id);
CREATE UNIQUE INDEX sellers_store_slug_key ON public.sellers USING btree (store_slug);
CREATE UNIQUE INDEX sellers_user_id_key ON public.sellers USING btree (user_id);
CREATE UNIQUE INDEX settings_key_key ON public.settings USING btree (key);
CREATE UNIQUE INDEX static_pages_slug_key ON public.static_pages USING btree (slug);
CREATE UNIQUE INDEX variant_combinations_sku_key ON public.variant_combinations USING btree (sku);
CREATE UNIQUE INDEX wishlist_items_wishlist_id_product_id_key ON public.wishlist_items USING btree (wishlist_id, product_id);
CREATE UNIQUE INDEX wishlists_user_id_key ON public.wishlists USING btree (user_id);
CREATE UNIQUE INDEX wishlists_user_id_unique ON public.wishlists USING btree (user_id);

ALTER TABLE public.addresses ENABLE ROW LEVEL SECURITY;
CREATE POLICY "admin_addresses_all" ON public.addresses FOR ALL TO public USING (is_admin());
CREATE POLICY "owner_addresses_all" ON public.addresses FOR ALL TO public USING ((auth.uid() = user_id));

ALTER TABLE public.analytics ENABLE ROW LEVEL SECURITY;
CREATE POLICY "admin_analytics_all" ON public.analytics FOR ALL TO public USING (is_admin());
CREATE POLICY "seller_own_analytics" ON public.analytics FOR SELECT TO public USING ((auth.uid() IN ( SELECT sellers.user_id
   FROM sellers
  WHERE (sellers.id = analytics.seller_id))));

ALTER TABLE public.banners ENABLE ROW LEVEL SECURITY;
CREATE POLICY "admin_banners_all" ON public.banners FOR ALL TO public USING (is_admin());
CREATE POLICY "public_read_active_banners" ON public.banners FOR SELECT TO public USING ((is_active = true));

ALTER TABLE public.bookmarks ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Users can create their own bookmarks" ON public.bookmarks FOR INSERT TO authenticated WITH CHECK ((auth.uid() = user_id));
CREATE POLICY "Users can delete their own bookmarks" ON public.bookmarks FOR DELETE TO authenticated USING ((auth.uid() = user_id));
CREATE POLICY "Users can view their own bookmarks" ON public.bookmarks FOR SELECT TO authenticated USING ((auth.uid() = user_id));
CREATE POLICY "admin_bookmarks_all" ON public.bookmarks FOR ALL TO public USING (is_admin());
CREATE POLICY "owner_bookmarks_all" ON public.bookmarks FOR ALL TO public USING ((auth.uid() = user_id));

ALTER TABLE public.brands ENABLE ROW LEVEL SECURITY;
CREATE POLICY "admin_brands_all" ON public.brands FOR ALL TO public USING (is_admin());
CREATE POLICY "public_read_active_brands" ON public.brands FOR SELECT TO public USING ((is_active = true));

ALTER TABLE public.cart_items ENABLE ROW LEVEL SECURITY;
CREATE POLICY "admin_cart_items_all" ON public.cart_items FOR ALL TO public USING (is_admin());
CREATE POLICY "owner_cart_items_all" ON public.cart_items FOR ALL TO public USING ((auth.uid() IN ( SELECT carts.user_id
   FROM carts
  WHERE (carts.id = cart_items.cart_id))));

ALTER TABLE public.carts ENABLE ROW LEVEL SECURITY;
CREATE POLICY "admin_carts_all" ON public.carts FOR ALL TO public USING (is_admin());
CREATE POLICY "owner_carts_all" ON public.carts FOR ALL TO public USING ((auth.uid() = user_id));

ALTER TABLE public.categories ENABLE ROW LEVEL SECURITY;
CREATE POLICY "admin_categories_all" ON public.categories FOR ALL TO public USING (is_admin());
CREATE POLICY "public_read_active_categories" ON public.categories FOR SELECT TO public USING ((status = 'active'::text));

ALTER TABLE public.chat_participants ENABLE ROW LEVEL SECURITY;
CREATE POLICY "participant_insert_chat_participants" ON public.chat_participants FOR INSERT TO public WITH CHECK ((auth.uid() = user_id));
CREATE POLICY "participant_select_chat_participants" ON public.chat_participants FOR SELECT TO public USING ((auth.uid() = user_id));

ALTER TABLE public.chats ENABLE ROW LEVEL SECURITY;
CREATE POLICY "participant_insert_chats" ON public.chats FOR INSERT TO public WITH CHECK ((auth.uid() IN ( SELECT chat_participants.user_id
   FROM chat_participants
  WHERE (chat_participants.chat_id = chats.id))));
CREATE POLICY "participant_select_chats" ON public.chats FOR SELECT TO public USING ((auth.uid() IN ( SELECT chat_participants.user_id
   FROM chat_participants
  WHERE (chat_participants.chat_id = chats.id))));

ALTER TABLE public.featured_product_payments ENABLE ROW LEVEL SECURITY;
CREATE POLICY "admin_featured_payments_all" ON public.featured_product_payments FOR ALL TO public USING (is_admin());
CREATE POLICY "seller_own_featured_payments" ON public.featured_product_payments FOR ALL TO public USING ((auth.uid() IN ( SELECT sellers.user_id
   FROM sellers
  WHERE (sellers.id = featured_product_payments.pharmacy_id))));

ALTER TABLE public.loyalty_points ENABLE ROW LEVEL SECURITY;
CREATE POLICY "admin_loyalty_points_all" ON public.loyalty_points FOR ALL TO public USING (is_admin());
CREATE POLICY "owner_loyalty_points_select" ON public.loyalty_points FOR SELECT TO public USING ((auth.uid() = user_id));
CREATE POLICY "system_loyalty_points_update" ON public.loyalty_points FOR UPDATE TO public USING ((auth.uid() = user_id)) WITH CHECK ((auth.uid() = user_id));

ALTER TABLE public.loyalty_transactions ENABLE ROW LEVEL SECURITY;
CREATE POLICY "admin_loyalty_transactions_all" ON public.loyalty_transactions FOR ALL TO public USING (is_admin());
CREATE POLICY "owner_loyalty_transactions_select" ON public.loyalty_transactions FOR SELECT TO public USING ((auth.uid() = user_id));

ALTER TABLE public.messages ENABLE ROW LEVEL SECURITY;
CREATE POLICY "participant_select_messages" ON public.messages FOR SELECT TO public USING ((auth.uid() IN ( SELECT chat_participants.user_id
   FROM chat_participants
  WHERE (chat_participants.chat_id = messages.chat_id))));
CREATE POLICY "sender_insert_messages" ON public.messages FOR INSERT TO public WITH CHECK ((auth.uid() = sender_id));
CREATE POLICY "sender_update_own_messages" ON public.messages FOR UPDATE TO public USING ((auth.uid() = sender_id)) WITH CHECK ((auth.uid() = sender_id));

ALTER TABLE public.notifications ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Users can insert notifications" ON public.notifications FOR INSERT TO authenticated WITH CHECK (((user_id = auth.uid()) OR (EXISTS ( SELECT 1
   FROM profiles
  WHERE ((profiles.id = auth.uid()) AND (profiles.role = 'admin'::text))))));
CREATE POLICY "Users can read own notifications" ON public.notifications FOR SELECT TO authenticated USING ((user_id = auth.uid()));
CREATE POLICY "users_delete_own_notifications" ON public.notifications FOR DELETE TO authenticated USING ((user_id = auth.uid()));
CREATE POLICY "users_insert_notifications" ON public.notifications FOR INSERT TO authenticated WITH CHECK (((user_id = auth.uid()) OR is_admin()));
CREATE POLICY "users_read_own_notifications" ON public.notifications FOR SELECT TO authenticated USING ((user_id = auth.uid()));
CREATE POLICY "users_update_own_notifications" ON public.notifications FOR UPDATE TO authenticated USING ((user_id = auth.uid())) WITH CHECK ((user_id = auth.uid()));

ALTER TABLE public.offer_products ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Admins full access on offer_products" ON public.offer_products FOR ALL TO authenticated USING ((EXISTS ( SELECT 1
   FROM profiles
  WHERE ((profiles.id = auth.uid()) AND (profiles.role = 'admin'::text))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM profiles
  WHERE ((profiles.id = auth.uid()) AND (profiles.role = 'admin'::text)))));
CREATE POLICY "Anyone can read active offers" ON public.offer_products FOR SELECT TO anon, authenticated USING ((is_active = true));
CREATE POLICY "Sellers manage own offers" ON public.offer_products FOR ALL TO authenticated USING ((pharmacy_id IN ( SELECT sellers.id
   FROM sellers
  WHERE (sellers.user_id = auth.uid())))) WITH CHECK ((pharmacy_id IN ( SELECT sellers.id
   FROM sellers
  WHERE (sellers.user_id = auth.uid()))));
CREATE POLICY "admin_offer_products_all" ON public.offer_products FOR ALL TO authenticated USING (is_admin()) WITH CHECK (is_admin());
CREATE POLICY "anon_read_active_offers" ON public.offer_products FOR SELECT TO anon, authenticated USING ((is_active = true));
CREATE POLICY "sellers_manage_own_offers" ON public.offer_products FOR ALL TO authenticated USING ((pharmacy_id IN ( SELECT sellers.id
   FROM sellers
  WHERE (sellers.user_id = auth.uid())))) WITH CHECK ((pharmacy_id IN ( SELECT sellers.id
   FROM sellers
  WHERE (sellers.user_id = auth.uid()))));

ALTER TABLE public.order_items ENABLE ROW LEVEL SECURITY;
CREATE POLICY "admin_order_items_all" ON public.order_items FOR ALL TO public USING (is_admin());
CREATE POLICY "customer_insert_order_items" ON public.order_items FOR INSERT TO public WITH CHECK ((auth.uid() = get_order_owner(order_id)));
CREATE POLICY "customer_view_own_order_items" ON public.order_items FOR SELECT TO public USING ((auth.uid() = get_order_owner(order_id)));
CREATE POLICY "seller_manage_own_order_items" ON public.order_items FOR ALL TO public USING ((seller_id IN ( SELECT sellers.id
   FROM sellers
  WHERE (sellers.user_id = auth.uid()))));

ALTER TABLE public.order_status_history ENABLE ROW LEVEL SECURITY;
CREATE POLICY "admin_order_status_history_all" ON public.order_status_history FOR ALL TO public USING (is_admin());
CREATE POLICY "owner_view_order_status_history" ON public.order_status_history FOR SELECT TO public USING (((auth.uid() IN ( SELECT orders.user_id
   FROM orders
  WHERE (orders.id = order_status_history.order_id))) OR (auth.uid() IN ( SELECT s.user_id
   FROM (order_items oi
     JOIN sellers s ON ((s.id = oi.seller_id)))
  WHERE (oi.order_id = order_status_history.order_id)))));

ALTER TABLE public.orders ENABLE ROW LEVEL SECURITY;
CREATE POLICY "admin_orders_all" ON public.orders FOR ALL TO public USING (is_admin());
CREATE POLICY "customer_insert_orders" ON public.orders FOR INSERT TO public WITH CHECK (((auth.uid() = user_id) AND (EXISTS ( SELECT 1
   FROM profiles
  WHERE ((profiles.id = auth.uid()) AND (profiles.role = 'customer'::text))))));
CREATE POLICY "customer_own_orders" ON public.orders FOR ALL TO public USING ((auth.uid() = user_id));
CREATE POLICY "seller_update_involved_orders" ON public.orders FOR UPDATE TO public USING ((EXISTS ( SELECT 1
   FROM order_items oi
  WHERE ((oi.order_id = orders.id) AND (oi.seller_id IN ( SELECT sellers.id
           FROM sellers
          WHERE (sellers.user_id = auth.uid())))))));
CREATE POLICY "seller_view_involved_orders" ON public.orders FOR SELECT TO public USING ((EXISTS ( SELECT 1
   FROM order_items oi
  WHERE ((oi.order_id = orders.id) AND (oi.seller_id IN ( SELECT sellers.id
           FROM sellers
          WHERE (sellers.user_id = auth.uid())))))));

ALTER TABLE public.payment_methods ENABLE ROW LEVEL SECURITY;
CREATE POLICY "admin_payment_methods_all" ON public.payment_methods FOR ALL TO public USING (is_admin());
CREATE POLICY "owner_payment_methods_all" ON public.payment_methods FOR ALL TO public USING ((auth.uid() = user_id));

ALTER TABLE public.payments ENABLE ROW LEVEL SECURITY;
CREATE POLICY "admin_payments_all" ON public.payments FOR ALL TO public USING (is_admin());
CREATE POLICY "owner_payments_all" ON public.payments FOR ALL TO public USING ((auth.uid() IN ( SELECT orders.user_id
   FROM orders
  WHERE (orders.id = payments.order_id))));

ALTER TABLE public.pharmacy_subscriptions ENABLE ROW LEVEL SECURITY;
CREATE POLICY "admin_subscriptions_all" ON public.pharmacy_subscriptions FOR ALL TO public USING (is_admin());
CREATE POLICY "seller_own_subscriptions" ON public.pharmacy_subscriptions FOR ALL TO public USING ((auth.uid() IN ( SELECT sellers.user_id
   FROM sellers
  WHERE (sellers.id = pharmacy_subscriptions.pharmacy_id))));

ALTER TABLE public.products ENABLE ROW LEVEL SECURITY;
CREATE POLICY "admin_products_all" ON public.products FOR ALL TO public USING (is_admin());
CREATE POLICY "public_read_published_products" ON public.products FOR SELECT TO public USING (((is_published = true) AND (approval_status = 'approved'::text)));
CREATE POLICY "seller_delete_products" ON public.products FOR DELETE TO public USING ((auth.uid() IN ( SELECT sellers.user_id
   FROM sellers
  WHERE (sellers.id = products.seller_id))));
CREATE POLICY "seller_insert_products" ON public.products FOR INSERT TO public WITH CHECK ((auth.uid() IN ( SELECT sellers.user_id
   FROM sellers
  WHERE (sellers.id = products.seller_id))));
CREATE POLICY "seller_select_own_products" ON public.products FOR SELECT TO public USING ((auth.uid() IN ( SELECT sellers.user_id
   FROM sellers
  WHERE (sellers.id = products.seller_id))));
CREATE POLICY "seller_update_products" ON public.products FOR UPDATE TO public USING ((auth.uid() IN ( SELECT sellers.user_id
   FROM sellers
  WHERE (sellers.id = products.seller_id))));

ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
CREATE POLICY "admin_profiles_all" ON public.profiles FOR ALL TO public USING (is_admin());
CREATE POLICY "owner_profiles_insert" ON public.profiles FOR INSERT TO public WITH CHECK ((auth.uid() = id));
CREATE POLICY "owner_profiles_select" ON public.profiles FOR SELECT TO public USING ((auth.uid() = id));
CREATE POLICY "owner_profiles_update" ON public.profiles FOR UPDATE TO public USING ((auth.uid() = id)) WITH CHECK ((auth.uid() = id));

ALTER TABLE public.promotions ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Admins full access on promotions" ON public.promotions FOR ALL TO authenticated USING ((EXISTS ( SELECT 1
   FROM profiles
  WHERE ((profiles.id = auth.uid()) AND (profiles.role = 'admin'::text))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM profiles
  WHERE ((profiles.id = auth.uid()) AND (profiles.role = 'admin'::text)))));
CREATE POLICY "Anyone can read active promotions" ON public.promotions FOR SELECT TO anon, authenticated USING ((status = 'active'::text));
CREATE POLICY "Sellers can read active promotions" ON public.promotions FOR SELECT TO authenticated USING (((status = 'active'::text) OR (EXISTS ( SELECT 1
   FROM profiles
  WHERE ((profiles.id = auth.uid()) AND (profiles.role = 'admin'::text))))));
CREATE POLICY "admin_promotions_all" ON public.promotions FOR ALL TO authenticated USING (is_admin()) WITH CHECK (is_admin());
CREATE POLICY "anon_read_active_promotions" ON public.promotions FOR SELECT TO anon, authenticated USING ((status = 'active'::text));
CREATE POLICY "sellers_read_promotions" ON public.promotions FOR SELECT TO authenticated USING (((status = 'active'::text) OR is_admin()));

ALTER TABLE public.reviews ENABLE ROW LEVEL SECURITY;
CREATE POLICY "admin_reviews_all" ON public.reviews FOR ALL TO public USING (is_admin());
CREATE POLICY "owner_reviews_all" ON public.reviews FOR ALL TO public USING ((auth.uid() = user_id));
CREATE POLICY "public_read_reviews" ON public.reviews FOR SELECT TO public USING (true);

ALTER TABLE public.seller_reviews ENABLE ROW LEVEL SECURITY;
CREATE POLICY "admin_seller_reviews_all" ON public.seller_reviews FOR ALL TO public USING (is_admin());
CREATE POLICY "customer_insert_seller_reviews" ON public.seller_reviews FOR INSERT TO public WITH CHECK (((auth.uid() = user_id) AND has_ordered_from_seller(auth.uid(), seller_id) AND (NOT (EXISTS ( SELECT 1
   FROM seller_reviews sr
  WHERE ((sr.seller_id = seller_reviews.seller_id) AND (sr.user_id = auth.uid())))))));
CREATE POLICY "owner_seller_reviews_all" ON public.seller_reviews FOR ALL TO public USING ((auth.uid() = user_id));
CREATE POLICY "public_read_seller_reviews" ON public.seller_reviews FOR SELECT TO public USING (true);

ALTER TABLE public.sellers ENABLE ROW LEVEL SECURITY;
CREATE POLICY "admin_sellers_all" ON public.sellers FOR ALL TO public USING (is_admin());
CREATE POLICY "owner_sellers_insert" ON public.sellers FOR INSERT TO public WITH CHECK ((auth.uid() = user_id));
CREATE POLICY "owner_sellers_select" ON public.sellers FOR SELECT TO public USING ((auth.uid() = user_id));
CREATE POLICY "owner_sellers_update" ON public.sellers FOR UPDATE TO public USING ((auth.uid() = user_id)) WITH CHECK ((auth.uid() = user_id));
CREATE POLICY "public_read_approved_sellers" ON public.sellers FOR SELECT TO public USING ((approval_status = 'approved'::text));

ALTER TABLE public.settings ENABLE ROW LEVEL SECURITY;
CREATE POLICY "admin_settings_all" ON public.settings FOR ALL TO public USING (is_admin());
CREATE POLICY "authenticated_read_settings" ON public.settings FOR SELECT TO public USING ((auth.role() = 'authenticated'::text));

ALTER TABLE public.static_pages ENABLE ROW LEVEL SECURITY;
CREATE POLICY "admin_static_pages_all" ON public.static_pages FOR ALL TO public USING (is_admin());
CREATE POLICY "public_read_static_pages" ON public.static_pages FOR SELECT TO public USING (true);

ALTER TABLE public.variant_combination_values ENABLE ROW LEVEL SECURITY;
CREATE POLICY "admin_variant_combination_values_all" ON public.variant_combination_values FOR ALL TO public USING (is_admin());
CREATE POLICY "public_read_variant_combination_values" ON public.variant_combination_values FOR SELECT TO public USING (true);

ALTER TABLE public.variant_combinations ENABLE ROW LEVEL SECURITY;
CREATE POLICY "admin_variant_combinations_all" ON public.variant_combinations FOR ALL TO public USING (is_admin());
CREATE POLICY "public_read_variant_combinations" ON public.variant_combinations FOR SELECT TO public USING (true);

ALTER TABLE public.variant_options ENABLE ROW LEVEL SECURITY;
CREATE POLICY "admin_variant_options_all" ON public.variant_options FOR ALL TO public USING (is_admin());
CREATE POLICY "public_read_variant_options" ON public.variant_options FOR SELECT TO public USING (true);
CREATE POLICY "seller_variant_options_write" ON public.variant_options FOR INSERT TO public WITH CHECK ((auth.uid() IN ( SELECT sellers.user_id
   FROM sellers)));

ALTER TABLE public.variant_values ENABLE ROW LEVEL SECURITY;
CREATE POLICY "admin_variant_values_all" ON public.variant_values FOR ALL TO public USING (is_admin());
CREATE POLICY "public_read_variant_values" ON public.variant_values FOR SELECT TO public USING (true);

ALTER TABLE public.wishlist_items ENABLE ROW LEVEL SECURITY;
CREATE POLICY "admin_wishlist_items_all" ON public.wishlist_items FOR ALL TO public USING (is_admin());
CREATE POLICY "owner_wishlist_items_all" ON public.wishlist_items FOR ALL TO public USING ((auth.uid() IN ( SELECT wishlists.user_id
   FROM wishlists
  WHERE (wishlists.id = wishlist_items.wishlist_id))));

ALTER TABLE public.wishlists ENABLE ROW LEVEL SECURITY;
CREATE POLICY "admin_wishlists_all" ON public.wishlists FOR ALL TO public USING (is_admin());
CREATE POLICY "owner_wishlists_all" ON public.wishlists FOR ALL TO public USING ((auth.uid() = user_id));
