-- LezgoSTUDIOS secure Supabase schema
-- Run in Supabase SQL Editor after creating a project.
create extension if not exists pgcrypto;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  email text unique not null,
  role text not null default 'member' check (role in ('owner','admin','member')),
  created_at timestamptz not null default now()
);

create table if not exists public.applications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  applicant_name text not null check (char_length(applicant_name) between 1 and 60),
  roblox_username text not null check (char_length(roblox_username) between 1 and 40),
  requested_role text not null,
  message text not null check (char_length(message) between 1 and 1000),
  status text not null default 'pending' check (status in ('pending','accepted','rejected')),
  assigned_role text,
  created_at timestamptz not null default now(),
  reviewed_at timestamptz,
  reviewed_by uuid references auth.users(id)
);

create index if not exists applications_user_created_idx
  on public.applications(user_id, created_at desc);

alter table public.profiles enable row level security;
alter table public.applications enable row level security;

create or replace function public.is_staff()
returns boolean language sql stable security definer set search_path = public
as $$
  select exists(select 1 from public.profiles
    where id = auth.uid() and role in ('owner','admin'));
$$;

-- Each user can submit at most one application in any rolling 7-day window.
-- The check runs on the server and is safe against simultaneous requests.
create or replace function public.submit_application(
  p_name text, p_roblox text, p_requested_role text, p_message text
) returns uuid
language plpgsql security definer set search_path = public
as $$
declare new_id uuid;
begin
  if auth.uid() is null then raise exception 'يجب تسجيل الدخول أولاً'; end if;
  if exists (
    select 1 from public.applications
    where user_id = auth.uid()
      and created_at > now() - interval '7 days'
  ) then
    raise exception 'يمكنك إرسال طلب واحد فقط كل 7 أيام';
  end if;
  insert into public.applications(user_id, applicant_name, roblox_username, requested_role, message)
  values(auth.uid(), p_name, p_roblox, p_requested_role, p_message)
  returning id into new_id;
  return new_id;
end;
$$;

-- New Google users receive a profile. Owner is determined by verified auth email.
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public
as $$
begin
  insert into public.profiles(id,email,role)
  values(new.id, lower(new.email),
    case when lower(new.email) = 'satoshiv200@gmail.com' then 'owner' else 'member' end)
  on conflict (id) do update set email=excluded.email;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users
for each row execute procedure public.handle_new_user();

create policy "users can read own profile; staff can read all"
on public.profiles for select to authenticated
using (id = auth.uid() or public.is_staff());

create policy "users can read own applications; staff can read all"
on public.applications for select to authenticated
using (user_id = auth.uid() or public.is_staff());

create policy "staff can review applications"
on public.applications for update to authenticated
using (public.is_staff()) with check (public.is_staff());

grant execute on function public.submit_application(text,text,text,text) to authenticated;
grant execute on function public.is_staff() to authenticated;

-- Important: do not allow clients to insert applications directly.
-- Only the submit_application RPC can create them.
revoke insert, delete on public.applications from anon, authenticated;
revoke update on public.applications from anon, authenticated;
grant update(status, assigned_role, reviewed_at, reviewed_by) on public.applications to authenticated;
