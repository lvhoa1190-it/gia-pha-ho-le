-- Ghi nhật ký kết quả khi Admin duyệt hoặc từ chối đề xuất xóa ảnh.
-- Hàm chạy trong transaction: cập nhật member_media và thêm member_changes cùng lúc.
create or replace function public.xu_ly_de_xuat_xoa_anh(
  p_media_id uuid,
  p_duyet boolean,
  p_ten_admin text
) returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_row public.member_media%rowtype;
  v_field text;
begin
  if public.current_role_name() <> 'admin' then
    raise exception 'Chi Admin moi duoc xu ly de xuat xoa anh';
  end if;
  select * into v_row
    from public.member_media
   where id = p_media_id
   for update;
  if not found then
    raise exception 'Khong tim thay anh can xu ly';
  end if;
  if coalesce(v_row.xoa_de_xuat_boi, '') = '' then
    raise exception 'De xuat xoa anh nay khong con o trang thai cho duyet';
  end if;
  if v_row.kind not in ('avatar', 'mo') then
    raise exception 'Loai anh khong ho tro de xuat xoa';
  end if;

  if v_row.kind = 'avatar' then
    v_field := 'ket_qua_de_xuat_xoa_anh_dai_dien';
  else
    v_field := 'ket_qua_de_xuat_xoa_anh_mo';
  end if;

  if p_duyet then
    delete from public.member_media where id = p_media_id;
  else
    update public.member_media
       set xoa_de_xuat_boi = '',
           xoa_de_xuat_luc = null,
           xoa_de_xuat_device_id = '',
           xoa_de_xuat_device_token_hash = ''
     where id = p_media_id;
  end if;

  insert into public.member_changes(
    member_id, field, old_value, new_value, changed_by, source, confirmed_by
  ) values (
    v_row.member_id,
    v_field,
    v_row.url,
    case when p_duyet then null else v_row.url end,
    left(coalesce(nullif(trim(p_ten_admin), ''), 'Admin'), 80),
    case when p_duyet then 'xoa-anh-admin-da-duyet' else 'xoa-anh-admin-tu-choi' end,
    case when p_duyet then 'Admin đã duyệt và xóa ảnh thành công' else 'Admin không duyệt xóa, giữ lại ảnh' end
  );
end;
$$;

revoke all on function public.xu_ly_de_xuat_xoa_anh(uuid, boolean, text) from public, anon;
grant execute on function public.xu_ly_de_xuat_xoa_anh(uuid, boolean, text) to authenticated;
