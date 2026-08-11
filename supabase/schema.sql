create extension if not exists "pgcrypto";

create table public.profiles (id uuid primary key references auth.users on delete cascade, name text, created_at timestamptz default now());
create table public.categories (id uuid primary key default gen_random_uuid(), user_id uuid references auth.users on delete cascade, name text not null, type text not null check (type in ('income','expense')), created_at timestamptz default now());
create table public.accounts (id uuid primary key default gen_random_uuid(), user_id uuid not null references auth.users on delete cascade, name text not null, type text not null, balance numeric(14,2) default 0, created_at timestamptz default now());
create table public.transactions (id uuid primary key default gen_random_uuid(), user_id uuid not null references auth.users on delete cascade, description text not null, amount numeric(14,2) not null check (amount > 0), type text not null check (type in ('income','expense')), category text not null, date date not null, account_id uuid references public.accounts on delete set null, created_at timestamptz default now());
create table public.financial_goals (id uuid primary key default gen_random_uuid(), user_id uuid not null references auth.users on delete cascade, name text not null, target numeric(14,2) not null, current numeric(14,2) default 0, created_at timestamptz default now());
create table public.recurring_transactions (id uuid primary key default gen_random_uuid(), user_id uuid not null references auth.users on delete cascade, description text not null, amount numeric(14,2) not null, type text not null check (type in ('income','expense')), category text not null, frequency text default 'monthly', start_date date not null, active boolean default true, created_at timestamptz default now());

alter table public.profiles enable row level security;
alter table public.categories enable row level security;
alter table public.accounts enable row level security;
alter table public.transactions enable row level security;
alter table public.financial_goals enable row level security;
alter table public.recurring_transactions enable row level security;

create policy "own profiles" on public.profiles for all using (auth.uid() = id) with check (auth.uid() = id);
create policy "own categories" on public.categories for all using (auth.uid() = user_id) with check (auth.uid() = user_id);
create policy "own accounts" on public.accounts for all using (auth.uid() = user_id) with check (auth.uid() = user_id);
create policy "own transactions" on public.transactions for all using (auth.uid() = user_id) with check (auth.uid() = user_id);
create policy "own goals" on public.financial_goals for all using (auth.uid() = user_id) with check (auth.uid() = user_id);
create policy "own recurring" on public.recurring_transactions for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

create or replace function public.handle_new_user() returns trigger language plpgsql security definer set search_path = public as $$ begin insert into public.profiles (id, name) values (new.id, coalesce(new.raw_user_meta_data->>'name', split_part(new.email, '@', 1))); return new; end; $$;
create trigger on_auth_user_created after insert on auth.users for each row execute procedure public.handle_new_user();
