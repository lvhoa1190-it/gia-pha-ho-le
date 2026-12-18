-- Keep the original proposer in changed_by; record the approving admin separately.
create or replace function public.xu_ly_de_xuat_xoa_anh(p_media_id uuid,p_duyet boolean,p_ten_admin text)
returns void language plpgsql security definer set search_path=public as $$
declare v_row public.member_media%rowtype; v_field text; v_admin text:=left(coalesce(nullif(trim(p_ten_admin),''),'Admin'),80);
begin
 if public.current_role_name()<>'admin' then raise exception 'Chi Admin moi duoc xu ly de xuat xoa anh'; end if;
 select * into v_row from public.member_media where id=p_media_id for update;
 if not found then raise exception 'Khong tim thay anh can xu ly'; end if;
 if coalesce(v_row.xoa_de_xuat_boi,'')='' then raise exception 'De xuat xoa anh nay khong con o trang thai cho duyet'; end if;
 if v_row.kind not in ('avatar','mo') then raise exception 'Loai anh khong ho tro de xuat xoa'; end if;
 v_field:=case when v_row.kind='avatar' then 'ket_qua_de_xuat_xoa_anh_dai_dien' else 'ket_qua_de_xuat_xoa_anh_mo' end;
 if p_duyet then delete from public.member_media where id=p_media_id;
 else update public.member_media set xoa_de_xuat_boi='',xoa_de_xuat_luc=null,xoa_de_xuat_device_id='',xoa_de_xuat_device_token_hash='' where id=p_media_id;
 end if;
 insert into public.member_changes(member_id,field,old_value,new_value,changed_by,source,confirmed_by)
 values(v_row.member_id,v_field,v_row.url,case when p_duyet then null else v_row.url end,
 left(coalesce(nullif(trim(v_row.xoa_de_xuat_boi),''),v_admin),80),
 case when p_duyet then 'xoa-anh-admin-da-duyet' else 'xoa-anh-admin-tu-choi' end,
 case when p_duyet then 'Admin '||v_admin||' đã duyệt đề xuất của '||left(v_row.xoa_de_xuat_boi,80)||' và xóa ảnh thành công'
 else 'Admin '||v_admin||' không duyệt đề xuất của '||left(v_row.xoa_de_xuat_boi,80)||', giữ lại ảnh' end);
end; $$;

-- Direct Admin deletion is separately recorded; approval deletion is logged by the RPC above.
create or replace function public.audit_admin_direct_media_delete()
returns trigger language plpgsql security definer set search_path=public as $$
declare v_actor text;
begin
 if public.current_role_name()='admin' and coalesce(old.xoa_de_xuat_boi,'')='' and old.kind in ('avatar','mo') then
  v_actor:=coalesce(nullif(current_setting('request.jwt.claims',true)::jsonb->>'email',''),'Admin');
  insert into public.member_changes(member_id,field,old_value,new_value,changed_by,source,confirmed_by)
  values(old.member_id,case when old.kind='avatar' then 'xoa_anh_dai_dien_truc_tiep' else 'xoa_anh_mo_truc_tiep' end,
  old.url,null,left(v_actor,80),'xoa-anh-admin-tu-xoa','Admin tự xóa trực tiếp (không phải duyệt đề xuất)');
 end if;
 return old;
end; $$;
drop trigger if exists trg_audit_admin_direct_media_delete on public.member_media;
create trigger trg_audit_admin_direct_media_delete before delete on public.member_media
for each row execute function public.audit_admin_direct_media_delete();
revoke all on function public.audit_admin_direct_media_delete() from public,anon,authenticated;
