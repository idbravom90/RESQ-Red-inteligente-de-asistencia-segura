-- Privileged emergency mutations. The browser can only execute these narrow RPCs.
create or replace function public.create_emergency(p_type text, p_latitude numeric default null, p_longitude numeric default null, p_accuracy numeric default null)
returns uuid language plpgsql security definer set search_path = public as $$
declare v_id uuid; v_user uuid := auth.uid();
begin
  if v_user is null or not public.is_active_user() then raise exception 'not authorized'; end if;
  if p_type not in ('medical','traffic','personal_safety','community','other') then raise exception 'invalid emergency type'; end if;
  if exists(select 1 from emergencies where user_id=v_user and status not in ('resolved','cancelled')) then raise exception 'active emergency already exists'; end if;
  if (p_latitude is null) <> (p_longitude is null) then raise exception 'incomplete location'; end if;
  insert into emergencies(user_id, emergency_type) values(v_user,p_type) returning id into v_id;
  if p_latitude is not null then insert into emergency_locations(emergency_id,latitude,longitude,accuracy) values(v_id,p_latitude,p_longitude,p_accuracy); end if;
  insert into emergency_recipients(emergency_id,recipient_id,recipient_type)
  select v_id, case when requester_id=v_user then contact_id else requester_id end, 'trusted_contact' from trusted_contacts where status='accepted' and (requester_id=v_user or contact_id=v_user);
  insert into notifications(user_id,emergency_id,title,message)
  select recipient_id,v_id,'Alerta RESQ','Un contacto autorizado necesita asistencia.' from emergency_recipients where emergency_id=v_id;
  insert into audit_logs(actor_id,action,entity_type,entity_id) values(v_user,'emergency.created','emergency',v_id);
  return v_id;
end; $$;
create or replace function public.cancel_emergency(p_emergency_id uuid) returns void language plpgsql security definer set search_path = public as $$
begin
  update emergencies set status='cancelled',updated_at=now(),resolved_at=now() where id=p_emergency_id and user_id=auth.uid() and status in ('pending','assigned');
  if not found then raise exception 'cannot cancel emergency'; end if;
  update emergency_access_grants set revoked_at=now() where emergency_id=p_emergency_id and revoked_at is null;
  update emergency_recipients set revoked_at=now() where emergency_id=p_emergency_id and revoked_at is null;
  insert into audit_logs(actor_id,action,entity_type,entity_id) values(auth.uid(),'emergency.cancelled','emergency',p_emergency_id);
end; $$;
revoke all on function public.create_emergency(text,numeric,numeric,numeric) from public;
revoke all on function public.cancel_emergency(uuid) from public;
grant execute on function public.create_emergency(text,numeric,numeric,numeric) to authenticated;
grant execute on function public.cancel_emergency(uuid) to authenticated;
