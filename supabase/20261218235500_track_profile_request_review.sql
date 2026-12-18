-- Persist who handled profile update proposals and when.
alter table public.pending_requests
  add column if not exists reviewed_by text,
  add column if not exists reviewed_at timestamptz;

comment on column public.pending_requests.reviewed_by is
  'Display name of the Admin who approved or rejected this request.';
comment on column public.pending_requests.reviewed_at is
  'Timestamp when the Admin approved or rejected this request.';
