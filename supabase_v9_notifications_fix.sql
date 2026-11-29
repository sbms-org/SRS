-- ============================================================================
-- ServiceBook v9: Notifications Table Fixes
-- Run this if notifications realtime subscriptions fail with:
--   "cannot add postgres_changes callbacks for realtime:notifications-channel
--    after subscribe()"
-- or if INSERT into notifications returns HTTP 400.
-- ============================================================================
-- Safe to run multiple times on any database state.
-- ============================================================================

-- 1. Ensure notifications.id gets a default UUID so INSERT works without
--    explicitly providing an id. (Fixes HTTP 400 on notification creation.)
ALTER TABLE public.notifications
  ALTER COLUMN id SET DEFAULT gen_random_uuid();

-- 2. Ensure notifications is in the supabase_realtime publication so that
--    postgres_changes listeners receive events.
--    (Fixes "cannot add callbacks after subscribe()" when the table is not
--     in the publication and Supabase rejects the subscription.)
DO $$
BEGIN
  ALTER PUBLICATION supabase_realtime ADD TABLE public.notifications;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

-- 3. Add/ensure the updated_at auto-trigger on notifications.
DROP TRIGGER IF EXISTS trg_notifications_updated_at ON public.notifications;
CREATE TRIGGER trg_notifications_updated_at
  BEFORE UPDATE ON public.notifications
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();
