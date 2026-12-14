-- Hani Planner: tabel data pribadi dan peran akun
create table if not exists public.planner_data (
  user_id uuid primary key references auth.users(id) on delete cascade,
  data jsonb not null default '{"income":{},"budgets":[],"goals":[],"wedding":[],"checks":[]}'::jsonb,
  updated_at timestamptz not null default now()
);
alter table public.planner_data enable row level security;
drop policy if exists "Users can read own planner data" on public.planner_data;
create policy "Users can read own planner data" on public.planner_data for select to authenticated using (auth.uid() = user_id);
drop policy if exists "Users can insert own planner data" on public.planner_data;
create policy "Users can insert own planner data" on public.planner_data for insert to authenticated with check (auth.uid() = user_id);
drop policy if exists "Users can update own planner data" on public.planner_data;
create policy "Users can update own planner data" on public.planner_data for update to authenticated using (auth.uid() = user_id) with check (auth.uid() = user_id);

-- Role akun: pengguna biasa secara default; hanya pemilik proyek yang dapat mengubah role melalui SQL.
create table if not exists public.profiles (
  user_id uuid primary key references auth.users(id) on delete cascade,
  role text not null default 'user' check (role in ('user','admin')),
  created_at timestamptz not null default now()
);
alter table public.profiles enable row level security;
drop policy if exists "Users can read own profile role" on public.profiles;
create policy "Users can read own profile role" on public.profiles
  for select to authenticated using (auth.uid() = user_id);

create or replace function public.handle_new_hani_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (user_id, role)
  values (new.id, case when lower(new.email) = 'hanifahnurlaeli31@gmail.com' then 'admin' else 'user' end)
  on conflict (user_id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created_hani on auth.users;
create trigger on_auth_user_created_hani
  after insert on auth.users
  for each row execute procedure public.handle_new_hani_user();

-- Berikan role Admin ke akun yang sudah terdaftar.
insert into public.profiles (user_id, role)
select id, 'admin'
from auth.users
where lower(email) = 'hanifahnurlaeli31@gmail.com'
on conflict (user_id) do update set role = 'admin';

-- Verifikasi: hasil harus menampilkan email tersebut dengan role admin.
select u.email, p.role
from auth.users u
join public.profiles p on p.user_id = u.id
where lower(u.email) = 'hanifahnurlaeli31@gmail.com';
