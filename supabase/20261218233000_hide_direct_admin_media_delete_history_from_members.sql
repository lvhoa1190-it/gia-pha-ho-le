-- Chỉ Admin được xem nhật ký thao tác tự xóa ảnh trực tiếp.
-- Thành viên vẫn xem được đề xuất, duyệt và từ chối đề xuất như trước.
alter table public.member_changes enable row level security;
drop policy if exists "member_changes read only" on public.member_changes;
drop policy if exists mch_read on public.member_changes;
create policy member_changes_role_scoped_read
on public.member_changes
for select to authenticated
using (
  public.current_role_name() = 'admin'
  or (
    public.current_role_name() = 'member'
    and source <> 'xoa-anh-admin-tu-xoa'
    and field not in ('xoa_anh_dai_dien_truc_tiep', 'xoa_anh_mo_truc_tiep')
  )
);
