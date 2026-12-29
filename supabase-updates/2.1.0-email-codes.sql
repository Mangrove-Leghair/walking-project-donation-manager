-- Adds the emailed code as a second step, beside the authenticator app.
-- The password step makes one session. The emailed code makes a second, short one,
-- which is used only to vouch for the first. Neither is enough alone.

create table private.email_checks (
  session_id uuid primary key,
  user_id    uuid not null references auth.users (id) on delete cascade,
  at         timestamptz not null default now()
);
create index email_checks_user on private.email_checks (user_id);
alter table private.email_checks enable row level security;
revoke all on private.email_checks from public, anon, authenticated;

create or replace function private.my_role() returns text
language sql stable security definer set search_path = '' as $$
  select m.role from public.members m
  where m.user_id = (select auth.uid())
    and ((select auth.jwt()) ->> 'aal' = 'aal2'
      or not (select c.two_step from private.config c)
      or exists (select 1 from private.email_checks e
                 where e.session_id::text = (select auth.jwt()) ->> 'session_id' and e.user_id = (select auth.uid())))
$$;

create or replace function public.my_access() returns jsonb
language sql stable security definer set search_path = '' as $$
  select jsonb_build_object(
    'role', (select m.role from public.members m where m.user_id = (select auth.uid())),
    'two_step', (select c.two_step from private.config c),
    'ok', private.my_role() is not null)
$$;

create function public.confirm_email_code(for_session uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare me uuid := auth.uid(); mine text := auth.jwt() ->> 'session_id';
begin
  if me is null or mine is null or mine = for_session::text
    -- the person asking has just typed a code sent to their email
    or not exists (select 1 from auth.sessions s join auth.mfa_amr_claims a on a.session_id = s.id
                   where s.id::text = mine and s.user_id = me and a.authentication_method = 'otp' and a.created_at > now() - interval '10 minutes')
    -- and the session being vouched for is their own, and began with their password
    or not exists (select 1 from auth.sessions s join auth.mfa_amr_claims a on a.session_id = s.id
                   where s.id = for_session and s.user_id = me and a.authentication_method = 'password')
  then raise exception 'The code could not be matched to your sign-in. Start again.' using errcode = '42501';
  end if;
  delete from private.email_checks e where e.user_id = me and not exists (select 1 from auth.sessions s where s.id = e.session_id);
  insert into private.email_checks (session_id, user_id) values (for_session, me) on conflict (session_id) do nothing;
end $$;
revoke execute on function public.confirm_email_code(uuid) from public, anon;
grant  execute on function public.confirm_email_code(uuid) to authenticated;

-- The admin screen: everyone with access, and any account that has none yet. Admins only.
create function public.people() returns table (email text, role text, account boolean, password_set boolean, last_change timestamptz)
language plpgsql stable security definer set search_path = '' as $$
begin
  if private.my_role() is distinct from 'admin' then raise exception 'Admins only.' using errcode = '42501'; end if;
  return query
    select coalesce(m.email, lower(u.email))::text, m.role, u.id is not null, coalesce(u.encrypted_password, '') <> '',
           (select max(r.at) from public.activity r where r.who = u.id)
    from public.members m full join auth.users u on u.id = m.user_id
    order by (m.role is null), 1;
end $$;
revoke execute on function public.people() from public, anon;
grant  execute on function public.people() to authenticated;
