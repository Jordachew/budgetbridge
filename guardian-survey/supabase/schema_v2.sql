-- Survey v2 (additive, run after schema.sql): editable welcome page and questions, custom answers, test data.
-- Everything below is safe to run twice.

-- 1. Responses: custom answers and a test flag
alter table public.survey_responses add column if not exists extra jsonb not null default '{}'::jsonb;
alter table public.survey_responses add column if not exists is_test boolean not null default false;
alter table public.survey_responses drop constraint if exists survey_responses_extra_check;
alter table public.survey_responses add constraint survey_responses_extra_check
  check (jsonb_typeof(extra) = 'object' and pg_column_size(extra) <= 6000);

-- The public can still only insert, and can never mark a row as test data.
drop policy if exists "anon can submit" on public.survey_responses;
create policy "anon can submit" on public.survey_responses
  for insert to anon, authenticated with check (is_test = false);

-- 2. The survey's wording (welcome page, thank-you page, question text, extra questions)
create table if not exists public.survey_config (
  id boolean primary key default true check (id),
  config jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now()
);
alter table public.survey_config enable row level security;
revoke all on public.survey_config from anon, authenticated;

-- 3. Password check shared by the admin functions (not callable from the API)
create or replace function public.survey_check_admin(p_password text)
returns void
language plpgsql
security definer
set search_path = public, extensions
as $$
begin
  if not exists (
    select 1 from public.survey_admin
    where password_hash = extensions.crypt(coalesce(p_password, ''), password_hash)
  ) then
    perform pg_sleep(1);
    raise exception 'invalid password' using errcode = '28000';
  end if;
end;
$$;
revoke all on function public.survey_check_admin(text) from public, anon, authenticated;

-- 4. Public read of the wording (the survey page needs it before anyone logs in)
create or replace function public.get_survey_config()
returns jsonb
language sql
stable
security definer
set search_path = public
as $$
  select coalesce((select config from public.survey_config where id), '{}'::jsonb)
$$;
revoke all on function public.get_survey_config() from public;
grant execute on function public.get_survey_config() to anon, authenticated;

-- 5. Admin: save the wording
create or replace function public.admin_save_survey_config(p_password text, p_config jsonb)
returns void
language plpgsql
security definer
set search_path = public, extensions
as $$
begin
  perform public.survey_check_admin(p_password);
  if p_config is null or jsonb_typeof(p_config) <> 'object' or octet_length(p_config::text) > 20000 then
    raise exception 'config is not valid' using errcode = '22023';
  end if;
  if jsonb_typeof(coalesce(p_config->'custom', '[]'::jsonb)) <> 'array' or jsonb_array_length(coalesce(p_config->'custom', '[]'::jsonb)) > 10 then
    raise exception 'at most 10 extra questions' using errcode = '22023';
  end if;
  insert into public.survey_config (id, config, updated_at) values (true, p_config, now())
  on conflict (id) do update set config = excluded.config, updated_at = now();
end;
$$;
revoke all on function public.admin_save_survey_config(text, jsonb) from public;
grant execute on function public.admin_save_survey_config(text, jsonb) to anon, authenticated;

-- 6. Admin: test data (clearly flagged, removable in one click)
create or replace function public.admin_seed_test_responses(p_password text, p_n int default 20)
returns int
language plpgsql
security definer
set search_path = public, extensions
as $$
declare
  n int := least(greatest(coalesce(p_n, 20), 1), 50);
  i int;
  p double precision;
  fam text;
  ins text[];
  ch text[];
  cos text[] := array['Sagicor','Advantage General','Fosrich','Guardian General','Jamaica National','ICWI','Beacon','Sagicor','Guardian','Advantage'];
  known text[] := array['fast claims','motor insurance','big company','good customer service','reliable and trusted','reasonable premiums','life insurance','auto cover','claims payout','television ads'];
  parishes text[] := array['Kingston','St. Andrew','St. Thomas','Portland','St. Mary','St. Ann','Trelawny','St. James','Hanover','Westmoreland','St. Elizabeth','Manchester','Clarendon','St. Catherine'];
  genders text[] := array['Male','Female','Female','Male','Prefer not to say'];
begin
  perform public.survey_check_admin(p_password);
  for i in 1..n loop
    p := random();
    fam := case when p < .12 then 'never' when p < .4 then 'name_only' when p < .8 then 'little' else 'a_lot' end;
    if random() < .3 then
      ins := array['None'];
    else
      select coalesce(array_agg(x), array['Auto']) into ins from unnest(array['Auto','Property','Commercial']) x where random() < .5;
    end if;
    if random() < .08 then
      ch := array['Nowhere'];
    else
      select coalesce(array_agg(c), array['Radio']) into ch
      from unnest(array['Newspaper','Radio','Social Media','Television','Email','Billboard','Transit','YouTube','Event']) c
      where random() < case when c in ('Radio','Social Media','Television') then .6 else .2 end;
    end if;
    insert into public.survey_responses (created_at, gender, parish, insurance_types, companies, known_for, familiarity, ad_channels, is_test)
    values (
      now() - random() * interval '10 days',
      genders[1 + floor(random() * 5)::int],
      parishes[1 + floor(random() * 14)::int],
      ins,
      array[cos[1 + floor(random() * 10)::int], cos[1 + floor(random() * 10)::int], cos[1 + floor(random() * 10)::int]],
      case when random() < .7 then known[1 + floor(random() * 10)::int] else null end,
      fam,
      ch,
      true
    );
  end loop;
  return n;
end;
$$;
revoke all on function public.admin_seed_test_responses(text, int) from public;
grant execute on function public.admin_seed_test_responses(text, int) to anon, authenticated;

create or replace function public.admin_delete_test_responses(p_password text)
returns int
language plpgsql
security definer
set search_path = public, extensions
as $$
declare n int;
begin
  perform public.survey_check_admin(p_password);
  delete from public.survey_responses where is_test;
  get diagnostics n = row_count;
  return n;
end;
$$;
revoke all on function public.admin_delete_test_responses(text) from public;
grant execute on function public.admin_delete_test_responses(text) to anon, authenticated;

-- admin_get_responses (schema.sql) returns setof survey_responses, so it now includes extra and is_test.
