-- Lệnh 032: lưu mã thiết bị cho đề xuất xóa ảnh để thanh thành viên
-- đếm đúng trên mọi lần tải lại / đổi mạng / mở lại ứng dụng.
alter table public.member_media
  add column if not exists xoa_de_xuat_device_id text not null default '',
  add column if not exists xoa_de_xuat_device_token_hash text not null default '';

drop function if exists public.de_xuat_xoa_anh(uuid, text);

create function public.de_xuat_xoa_anh(
  p_media_id uuid,
  p_ten_nguoi_de_xuat text,
  p_device_id text,
  p_device_token_hash text
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_row public.member_media%rowtype;
begin
  if public.current_role_name() not in ('admin','member') then
    raise exception 'Chua dang nhap';
  end if;
  if coalesce(trim(p_ten_nguoi_de_xuat),'') = '' then
    raise exception 'Phai dien ten nguoi de xuat';
  end if;
  if coalesce(trim(p_device_id),'') = '' or coalesce(trim(p_device_token_hash),'') = '' then
    raise exception 'Thieu thong tin nhan dien thiet bi gui de xuat';
  end if;

  select * into v_row
    from public.member_media
   where id = p_media_id
   for update;

  if not found then
    raise exception 'Khong co anh nay';
  end if;
  if v_row.kind not in ('mo','avatar') then
    raise exception 'Chi de xuat xoa anh mo va anh dai dien';
  end if;
  if coalesce(v_row.xoa_de_xuat_boi,'') <> '' then
    return;
  end if;

  update public.member_media
     set xoa_de_xuat_boi = left(trim(p_ten_nguoi_de_xuat), 80),
         xoa_de_xuat_luc = now(),
         xoa_de_xuat_device_id = trim(p_device_id),
         xoa_de_xuat_device_token_hash = trim(p_device_token_hash)
   where id = p_media_id;

  insert into public.member_changes(member_id, field, old_value, new_value, changed_by, source)
  values (
    v_row.member_id,
    case when v_row.kind = 'avatar' then 'de_xuat_xoa_anh_dai_dien' else 'de_xuat_xoa_anh_mo' end,
    v_row.url, null, left(trim(p_ten_nguoi_de_xuat), 80),
    'xoa-anh-' || public.current_role_name()
  );
end;
$$;

revoke execute on function public.de_xuat_xoa_anh(uuid, text, text, text) from anon, public;
grant execute on function public.de_xuat_xoa_anh(uuid, text, text, text) to authenticated;
