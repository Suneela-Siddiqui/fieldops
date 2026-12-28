-- PRACFIELD-76. On its own because a new enum value can't be used in the
-- transaction that adds it.
alter type public.request_status add value 'cancelled';
