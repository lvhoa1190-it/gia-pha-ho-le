-- Store the target member ID on each device notification so member clients
-- can open the exact profile without querying pending_requests under member RLS.
alter table public.device_notifications
  add column if not exists target_id text not null default '';
