-- Thành viên chỉ được đọc đề xuất đang chờ của chính thiết bị đã gửi.
-- Supabase client gửi x-device-id và x-device-token trong mọi request;
-- DB băm token bằng SHA-256 để đối chiếu với device_token_hash đã lưu.
-- Admin tiếp tục dùng policy pr_admin hiện có.
drop policy if exists pr_member_read_own_device on public.pending_requests;
create policy pr_member_read_own_device
on public.pending_requests
for select
to authenticated
using (
  public.current_role_name() = 'member'
  and device_id = coalesce(current_setting('request.headers', true)::jsonb ->> 'x-device-id', '')
  and device_token_hash = encode(
    sha256(convert_to(coalesce(current_setting('request.headers', true)::jsonb ->> 'x-device-token', ''), 'UTF8')),
    'hex'
  )
);
