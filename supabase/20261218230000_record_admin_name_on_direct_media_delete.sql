-- Record the friendly Admin name for direct avatar/grave-photo deletion.
create or replace function public.audit_admin_direct_media_delete()
returns trigger language plpgsql security definer set search_path=public as $$
declare v_actor text;
begin
 if public.current_role_name()='admin' and coalesce(old.xoa_de_xuat_boi,'')='' and old.kind in ('avatar','mo') then
  v_actor:=coalesce(nullif(trim(current_setting('app.admin_delete_actor',true)),''),nullif(current_setting('request.jwt.claims',true)::jsonb->>'email',''),'Admin');
  insert into public.member_changes(member_id,field,old_value,new_value,changed_by,source,confirmed_by)
  values(old.member_id,case when old.kind='avatar' then 'xoa_anh_dai_dien_truc_tiep' else 'xoa_anh_mo_truc_tiep' end,
  old.url,null,left('Admin ('||v_actor||')',80),'xoa-anh-admin-tu-xoa','Admin tự xóa trực tiếp bởi ('||v_actor||') — không phải duyệt đề xuất');
 end if;
 return old;
end; $$;

create or replace function public.xoa_anh_admin_truc_tiep(p_media_id uuid,p_ten_admin text)
returns void language plpgsql security definer set search_path=public as $$
declare v_admin text:=left(coalesce(nullif(trim(p_ten_admin),''),'Admin'),80);
begin
 if public.current_role_name()<>'admin' then raise exception 'Chi Admin moi duoc xoa anh truc tiep'; end if;
 perform set_config('app.admin_delete_actor',v_admin,true);
 delete from public.member_media where id=p_media_id and kind in ('avatar','mo') and coalesce(xoa_de_xuat_boi,'')='';
 if not found then raise exception 'Khong tim thay anh hoac anh dang cho duyet'; end if;
end; $$;
revoke all on function public.xoa_anh_admin_truc_tiep(uuid,text) from public,anon;
grant execute on function public.xoa_anh_admin_truc_tiep(uuid,text) to authenticated;
