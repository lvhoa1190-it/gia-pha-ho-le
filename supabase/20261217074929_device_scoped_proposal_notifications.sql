-- Device-scoped notifications for member proposal decisions.
-- Each browser stores a random device token. Only its SHA-256 hash is stored
-- in the database; RLS compares it with the x-device-token request header.

alter table public.pending_requests
  add column if not exists device_id text not null default '',
  add column if not exists device_token_hash text not null default '';

create table if not exists public.device_notifications (
  id uuid primary key default gen_random_uuid(),
  device_id text not null,
  device_token_hash text not null,
  request_id text not null,
  status text not null check (status in ('APPROVED', 'REJECTED')),
  target_name text not null default '',
  sender_name text not null default '',
  note text not null default '',
  created_at timestamptz not null default now(),
  read_at timestamptz
);

create index if not exists device_notifications_device_created_idx
  on public.device_notifications (device_token_hash, created_at desc);

alter table public.device_notifications enable row level security;
grant select on public.device_notifications to authenticated;
grant insert, update on public.device_notifications to authenticated;

drop policy if exists device_notifications_read_own on public.device_notifications;
create policy device_notifications_read_own
  on public.device_notifications
  for select to authenticated
  using (
    public.current_role_name() = 'admin'
    or (
      public.current_role_name() = 'member'
      and device_token_hash = encode(
        extensions.digest(
          coalesce(current_setting('request.headers', true)::jsonb ->> 'x-device-token', ''),
          'sha256'
        ),
        'hex'
      )
    )
  );

drop policy if exists device_notifications_admin_insert on public.device_notifications;
create policy device_notifications_admin_insert
  on public.device_notifications
  for insert to authenticated
  with check (public.current_role_name() = 'admin');

drop policy if exists device_notifications_read_mark_own on public.device_notifications;
create policy device_notifications_read_mark_own
  on public.device_notifications
  for update to authenticated
  using (
    public.current_role_name() = 'admin'
    or (
      public.current_role_name() = 'member'
      and device_token_hash = encode(
        extensions.digest(
          coalesce(current_setting('request.headers', true)::jsonb ->> 'x-device-token', ''),
          'sha256'
        ),
        'hex'
      )
    )
  )
  with check (
    public.current_role_name() = 'admin'
    or (
      public.current_role_name() = 'member'
      and device_token_hash = encode(
        extensions.digest(
          coalesce(current_setting('request.headers', true)::jsonb ->> 'x-device-token', ''),
          'sha256'
        ),
        'hex'
      )
    )
  );

do $$
begin
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'device_notifications'
  ) then
    alter publication supabase_realtime add table public.device_notifications;
  end if;
end $$;
