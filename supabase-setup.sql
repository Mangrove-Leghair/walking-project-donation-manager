-- Walking Project donor management: database setup for Supabase
-- Run once in a NEW project: SQL Editor > New query > paste > Run.
-- FIRST change you@example.org near the end to your own email.
--
-- Who can do what
--   admin   everything, and decides who has access
--   editor  add and change donors, donations, notes, tasks, receipts
--   viewer  look and download only (for the CA)
-- Anyone else, signed in or not, sees nothing.

begin;

create schema if not exists private;
revoke all on schema private from public, anon, authenticated;
grant usage on schema private to authenticated;

-- ---------- people and access ----------
create table public.members (
  email      text primary key check (email = lower(btrim(email)) and email like '%_@_%'),
  user_id    uuid unique references auth.users (id) on delete set null,
  role       text not null check (role in ('admin', 'editor', 'viewer')),
  added_at   timestamptz not null default now(),
  added_by   uuid default auth.uid()
);

-- Two-step sign-in is required. To turn it off (not advised): update private.config set two_step = false;
create table private.config (
  only_row boolean primary key default true check (only_row),
  two_step boolean not null default true
);
insert into private.config default values;

-- The role of the person asking, or null when they have no access
create function private.my_role() returns text
language sql stable security definer set search_path = '' as $$
  select m.role from public.members m
  where m.user_id = (select auth.uid())
    and ((select auth.jwt()) ->> 'aal' = 'aal2' or not (select c.two_step from private.config c))
$$;

-- Tells the app what to show after the password step. Gives no donor data.
create function public.my_access() returns jsonb
language sql stable security definer set search_path = '' as $$
  select jsonb_build_object(
    'role', (select m.role from public.members m where m.user_id = (select auth.uid())),
    'two_step', (select c.two_step from private.config c))
$$;

-- Links a sign-in to its invitation by email. The app can never set user_id itself:
-- it is filled in here, and the app is only allowed to update the role column.
create function private.link_member() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  new.email := lower(btrim(new.email));
  new.user_id := (select u.id from auth.users u where lower(u.email) = new.email order by u.id limit 1);
  new.added_at := now();
  new.added_by := auth.uid();
  return new;
end $$;
create trigger link_member before insert on public.members
  for each row execute function private.link_member();

create function private.link_new_user() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  update public.members set user_id = new.id where email = lower(new.email) and user_id is null;
  return new;
end $$;
create trigger wp_link_new_user after insert on auth.users
  for each row execute function private.link_new_user();

create function private.keep_an_admin() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  perform pg_advisory_xact_lock(7311);
  if not exists (select 1 from public.members where role = 'admin') then
    raise exception 'There must be at least one admin.';
  end if;
  return null;
end $$;
create trigger keep_an_admin after update or delete on public.members
  for each statement execute function private.keep_an_admin();

-- ---------- everything the app stores ----------
create table public.records (
  kind       text not null check (kind in ('donation','don','row','mail','rem','okd','trk','tag','merge','note','task','filed','bank','btag','setl','setting','rc')),
  key        text not null check (length(key) between 1 and 300),
  data       jsonb not null default '{}',
  deleted    boolean not null default false,
  updated_at timestamptz not null default now(),
  updated_by uuid,
  primary key (kind, key),
  check (pg_column_size(data) < 1000000)
);
create index records_updated on public.records (updated_at);

create function private.stamp_record() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  new.updated_at := clock_timestamp();
  new.updated_by := auth.uid();
  if new.deleted then new.data := '{}'; end if;   -- a removed record keeps no donor data
  return new;
end $$;
create trigger stamp_record before insert or update on public.records
  for each row execute function private.stamp_record();

-- ---------- who did what ----------
create table public.activity (
  id     bigint generated always as identity primary key,
  at     timestamptz not null default clock_timestamp(),
  who    uuid,
  email  text,
  kind   text not null,
  key    text not null,
  donor  text,
  action text not null
);
create index activity_key on public.activity (key);
create index activity_donor on public.activity (donor);

create function private.log_record() returns trigger
language plpgsql security definer set search_path = '' as $$
declare d jsonb;
begin
  if tg_op = 'UPDATE' and new.data = old.data and new.deleted = old.deleted then return null; end if;
  if new.kind in ('bank', 'setl', 'rem') then return null; end if;
  if new.kind = 'donation' and coalesce(new.data ->> 'src', case when tg_op = 'UPDATE' then old.data ->> 'src' end) is distinct from 'M' then return null; end if;
  d := case when new.deleted and tg_op = 'UPDATE' then old.data else new.data end;
  insert into public.activity (who, email, kind, key, donor, action)
  values (auth.uid(), auth.jwt() ->> 'email', new.kind, new.key,
          case when jsonb_typeof(d) = 'object' then d ->> 'k' end,
          case when new.deleted then 'removed' when tg_op = 'INSERT' or old.deleted then 'added' else 'changed' end);
  return null;
end $$;

-- ---------- receipt numbers: given out by the database, so two people can never get the same one ----------
create table private.receipt_counter (year int primary key, last int not null);

create function public.issue_receipts(items jsonb, prefix text) returns table (id text, receipt text)
language plpgsql security definer set search_path = '' as $$
declare it record; n int; have text;
begin
  if private.my_role() is null or private.my_role() not in ('admin', 'editor') then
    raise exception 'Your access is view only.' using errcode = '42501';
  end if;
  if prefix !~ '^[A-Za-z0-9-]{1,12}$' then raise exception 'The receipt prefix can have letters, digits and hyphens only.'; end if;
  perform pg_advisory_xact_lock(7312);
  for it in select x ->> 'id' as rid, (x ->> 'year')::int as y from jsonb_array_elements(items) with ordinality t(x, o) order by o loop
    if it.y not between 2000 and 2100 then raise exception 'Unexpected year.'; end if;
    if not exists (select 1 from public.records r where r.kind = 'donation' and r.key = it.rid and not r.deleted) then
      raise exception 'Donation % is not saved yet.', it.rid;
    end if;
    select r.data #>> '{}' into have from public.records r where r.kind = 'rc' and r.key = it.rid and not r.deleted;
    if not found then
      insert into private.receipt_counter as c (year, last) values (it.y, 1)
        on conflict (year) do update set last = c.last + 1 returning last into n;
      have := format('%s/%s-%s/%s', prefix, it.y, lpad(((it.y + 1) % 100)::text, 2, '0'), lpad(n::text, 4, '0'));
      insert into public.records (kind, key, data) values ('rc', it.rid, to_jsonb(have));
    end if;
    id := it.rid; receipt := have; return next;
  end loop;
end $$;

-- Brings in receipt numbers from a backup of the offline app, and continues after them. Admin only.
create function public.restore_receipts(numbers jsonb) returns int
language plpgsql security definer set search_path = '' as $$
declare it record; done int := 0; m text[];
begin
  if private.my_role() is distinct from 'admin' then raise exception 'Only an admin can bring in receipt numbers.' using errcode = '42501'; end if;
  perform pg_advisory_xact_lock(7312);
  for it in select k, v from jsonb_each_text(numbers) t(k, v) loop
    m := regexp_match(it.v, '^[A-Za-z0-9-]{1,12}/(\d{4})-\d{2}/(\d{4,})$');
    if m is null then raise exception 'Unexpected receipt number %.', it.v; end if;
    if exists (select 1 from public.records r where r.kind = 'rc' and r.key <> it.k and r.data #>> '{}' = it.v) then
      raise exception 'Receipt number % is already used.', it.v;
    end if;
    insert into public.records (kind, key, data) values ('rc', it.k, to_jsonb(it.v)) on conflict do nothing;
    insert into private.receipt_counter as c (year, last) values (m[1]::int, m[2]::int)
      on conflict (year) do update set last = greatest(c.last, excluded.last);
    done := done + 1;
  end loop;
  return done;
end $$;

-- ---------- locks ----------
alter table public.members  enable row level security;
alter table public.records  enable row level security;
alter table public.activity enable row level security;
alter table private.config  enable row level security;
alter table private.receipt_counter enable row level security;

revoke all on public.members, public.records, public.activity from public, anon, authenticated;
revoke all on private.config, private.receipt_counter from public, anon, authenticated;
grant select, insert, delete on public.members to authenticated;
grant update (role) on public.members to authenticated;
grant select on public.records, public.activity to authenticated;
grant insert (kind, key, data, deleted), update (kind, key, data, deleted) on public.records to authenticated;

create policy "members can see the team"  on public.members for select to authenticated using ((select private.my_role()) is not null);
create policy "admins add people"         on public.members for insert to authenticated with check ((select private.my_role()) = 'admin');
create policy "admins change roles"       on public.members for update to authenticated using ((select private.my_role()) = 'admin') with check ((select private.my_role()) = 'admin');
create policy "admins remove people"      on public.members for delete to authenticated using ((select private.my_role()) = 'admin');

create policy "members can read records"  on public.records for select to authenticated using ((select private.my_role()) is not null);
create policy "editors add records"       on public.records for insert to authenticated with check ((select private.my_role()) in ('admin','editor') and kind <> 'rc');
create policy "editors change records"    on public.records for update to authenticated using ((select private.my_role()) in ('admin','editor') and kind <> 'rc') with check ((select private.my_role()) in ('admin','editor') and kind <> 'rc');

create policy "members can read activity" on public.activity for select to authenticated using ((select private.my_role()) is not null);

revoke execute on all functions in schema private from public, anon, authenticated;
grant  execute on function private.my_role() to authenticated;
revoke execute on function public.my_access(), public.issue_receipts(jsonb, text), public.restore_receipts(jsonb) from public, anon;
grant  execute on function public.my_access(), public.issue_receipts(jsonb, text), public.restore_receipts(jsonb) to authenticated;

create trigger log_record after insert or update on public.records
  for each row execute function private.log_record();

-- ---------- the first admin: put your own email here ----------
do $$ declare my_email text := 'you@example.org'; begin
  if my_email = 'you@example.org' then raise exception 'Change you@example.org to your own email near the end of this file, then run it again. Nothing was changed.'; end if;
  insert into public.members (email, role) values (lower(btrim(my_email)), 'admin');
end $$;

commit;
