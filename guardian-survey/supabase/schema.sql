-- Guardian awareness survey: schema, RLS and admin RPC
create extension if not exists pgcrypto with schema extensions;

create table if not exists public.survey_responses (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null default now(),
  gender text not null check (gender in ('Male','Female','Prefer not to say')),
  parish text not null check (char_length(parish) between 2 and 40),
  insurance_types text[] not null check (cardinality(insurance_types) between 1 and 4),
  companies text[] not null check (cardinality(companies) between 1 and 3),
  known_for text check (known_for is null or char_length(known_for) <= 500),
  familiarity text not null check (familiarity in ('a_lot','little','name_only','never')),
  ad_channels text[] not null check (cardinality(ad_channels) between 1 and 10)
);

alter table public.survey_responses enable row level security;

-- Anyone may submit; nobody can read/update/delete through the public API.
drop policy if exists "anon can submit" on public.survey_responses;
create policy "anon can submit" on public.survey_responses
  for insert to anon, authenticated with check (true);
revoke all on public.survey_responses from anon, authenticated;
grant insert on public.survey_responses to anon, authenticated;

-- Admin password lives only as a bcrypt hash, in a table the API cannot touch.
create table if not exists public.survey_admin (
  id boolean primary key default true check (id),
  password_hash text not null
);
alter table public.survey_admin enable row level security;
revoke all on public.survey_admin from anon, authenticated;

insert into public.survey_admin (password_hash)
values (extensions.crypt('ADMIN', extensions.gen_salt('bf')))
on conflict (id) do nothing;

-- Password-checked read access to responses.
create or replace function public.admin_get_responses(p_password text)
returns setof public.survey_responses
language plpgsql
security definer
set search_path = public, extensions
as $$
begin
  if not exists (
    select 1 from public.survey_admin
    where password_hash = extensions.crypt(coalesce(p_password,''), password_hash)
  ) then
    perform pg_sleep(1);  -- slow down guessing
    raise exception 'invalid password' using errcode = '28000';
  end if;
  return query select * from public.survey_responses order by created_at desc;
end;
$$;
revoke all on function public.admin_get_responses(text) from public;
grant execute on function public.admin_get_responses(text) to anon, authenticated;
