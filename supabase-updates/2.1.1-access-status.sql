-- The Access screen shows who has signed in at least once. (Supabase gives every new
-- account a random password, so "has a password" says nothing about the person.)
drop function public.people();
create function public.people() returns table (email text, role text, account boolean, signed_in boolean, last_change timestamptz)
language plpgsql stable security definer set search_path = '' as $$
begin
  if private.my_role() is distinct from 'admin' then raise exception 'Admins only.' using errcode = '42501'; end if;
  return query
    select coalesce(m.email, lower(u.email))::text, m.role, u.id is not null, u.last_sign_in_at is not null,
           (select max(r.at) from public.activity r where r.who = u.id)
    from public.members m full join auth.users u on u.id = m.user_id
    order by (m.role is null), 1;
end $$;
revoke execute on function public.people() from public, anon;
grant  execute on function public.people() to authenticated;
