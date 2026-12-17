-- Cho phép con dâu chưa rõ chồng được lưu theo liên kết id_bo.
-- Vợ đã xác định chồng vẫn bắt buộc id_chong và kiểm tra vai trò/đời như cũ.
do $migration$
declare
  v_def text;
  v_old text := $old$    if v_rule is null and v_vai_tro = 'vo_dau' then
      if v_id_chong = '' then
        v_rule := 'R2'; v_msg := 'Vợ/con dâu chưa gắn id_chong.';
      else$old$;
  v_new text := $new$    -- Con dâu chưa rõ chồng: nếu đã gắn id_bo thì kiểm tra theo quan hệ
    -- bố-con ở nhánh bên dưới; chỉ vợ đã có chồng mới kiểm tra id_chong.
    if v_rule is null and v_vai_tro = 'vo_dau' and v_id_chong <> '' then
      if v_id_chong = '' then
        v_rule := 'R2'; v_msg := 'Vợ/con dâu chưa gắn id_chong.';
      else$new$;
begin
  select pg_get_functiondef('public.save_members(jsonb)'::regprocedure) into v_def;
  if position(v_old in v_def) = 0 then
    raise exception 'Không tìm thấy đoạn R2 cũ trong save_members; dừng để tránh sửa nhầm.';
  end if;
  v_def := replace(v_def, v_old, v_new);
  execute v_def;
end
$migration$;
