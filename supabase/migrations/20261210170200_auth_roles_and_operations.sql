-- Account bootstrap and privileged administrative/responder operations.
create or replace function public.handle_new_user() returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into public.profiles(id,full_name) values(new.id,coalesce(nullif(trim(new.raw_user_meta_data->>'full_name'),''),split_part(new.email,'@',1)));
  insert into public.user_roles(user_id,role) values(new.id,'citizen');
  return new;
end; $$;
drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users for each row execute procedure public.handle_new_user();

create policy "read own verification" on public.responder_verifications for select using(user_id=auth.uid() or public.is_admin());
create policy "submit own verification" on public.responder_verifications for insert with check(user_id=auth.uid() and public.is_active_user());
create policy "view own response" on public.emergency_responses for select using(responder_id=auth.uid() or public.is_admin());
create policy "view own recipient" on public.emergency_recipients for select using(recipient_id=auth.uid() or public.is_admin());
create policy "view own grants" on public.emergency_access_grants for select using(user_id=auth.uid() or granted_by=auth.uid() or public.is_admin());
create policy "admin manage reports" on public.reports for update using(public.is_admin()) with check(public.is_admin());

create or replace function public.respond_to_emergency(p_emergency_id uuid, p_response text)
returns void language plpgsql security definer set search_path = public as $$
declare v_user uuid := auth.uid();
begin
  if v_user is null or not public.is_active_user() then raise exception 'not authorized'; end if;
  if p_response not in ('accepted','rejected','completed') then raise exception 'invalid response'; end if;
  if not exists(select 1 from user_roles where user_id=v_user and role='responder') or not exists(select 1 from responder_verifications where user_id=v_user and status='approved') then raise exception 'verified responder required'; end if;
  update emergency_responses set status=p_response,accepted_at=case when p_response='accepted' then now() else accepted_at end,completed_at=case when p_response='completed' then now() else completed_at end where emergency_id=p_emergency_id and responder_id=v_user and status in ('assigned','accepted');
  if not found then raise exception 'response is not assigned to this responder'; end if;
  update emergencies set status=case when p_response='accepted' then 'accepted'::emergency_status when p_response='completed' then 'resolved'::emergency_status else status end,updated_at=now(),resolved_at=case when p_response='completed' then now() else resolved_at end where id=p_emergency_id;
  if p_response='completed' then update emergency_access_grants set revoked_at=now() where emergency_id=p_emergency_id and revoked_at is null; end if;
  insert into audit_logs(actor_id,action,entity_type,entity_id) values(v_user,'emergency.response.'||p_response,'emergency',p_emergency_id);
end; $$;

create or replace function public.review_responder_verification(p_verification_id uuid, p_approved boolean)
returns void language plpgsql security definer set search_path = public as $$
declare v_subject uuid;
begin
  if not public.is_admin() then raise exception 'admin required'; end if;
  select user_id into v_subject from responder_verifications where id=p_verification_id and status='pending' for update;
  if v_subject is null or v_subject=auth.uid() then raise exception 'invalid verification'; end if;
  update responder_verifications set status=case when p_approved then 'approved' else 'rejected' end,reviewed_by=auth.uid(),reviewed_at=now() where id=p_verification_id;
  if p_approved then insert into user_roles(user_id,role) values(v_subject,'responder') on conflict(user_id,role) do nothing; end if;
  insert into audit_logs(actor_id,action,entity_type,entity_id,metadata) values(auth.uid(),case when p_approved then 'verification.approved' else 'verification.rejected' end,'responder_verification',p_verification_id,jsonb_build_object('user_id',v_subject));
end; $$;

create or replace function public.admin_dashboard_stats()
returns jsonb language sql stable security definer set search_path = public as $$
  select case when public.is_admin() then jsonb_build_object(
    'users',(select count(*) from profiles where suspended_at is null),
    'responders',(select count(distinct user_id) from responder_verifications where status='approved'),
    'active_emergencies',(select count(*) from emergencies where status not in ('resolved','cancelled')),
    'resolved_emergencies',(select count(*) from emergencies where status='resolved'),
    'pending_verifications',(select count(*) from responder_verifications where status='pending')
  ) else null end
$$;
revoke all on function public.respond_to_emergency(uuid,text), public.review_responder_verification(uuid,boolean), public.admin_dashboard_stats() from public;
grant execute on function public.respond_to_emergency(uuid,text), public.review_responder_verification(uuid,boolean), public.admin_dashboard_stats() to authenticated;

alter publication supabase_realtime add table public.emergencies, public.emergency_responses, public.notifications;
