-- ============================================================
-- SOLOFTS — Access rules and live safety scores
-- Run AFTER 003_signup_username.sql. Safe to run more than once.
-- ============================================================

-- Travel dates and destinations must never be visible to logged-out visitors.
drop policy if exists "Encounters are public" on public.encounters;
drop policy if exists "Members can view encounters" on public.encounters;
create policy "Members can view encounters" on public.encounters
  for select to authenticated using (true);

-- The materialized view was never refreshed, so new safety reports would not
-- have appeared. A normal view is always current.
do $$ begin
  if exists (select 1 from pg_matviews where schemaname = 'public' and matviewname = 'city_safety_scores') then
    drop materialized view public.city_safety_scores;
  end if;
end $$;
create or replace view public.city_safety_scores with (security_invoker = true) as
  select
    city, country, country_code,
    avg(lat) as lat,
    avg(lng) as lng,
    round(avg(safety_score)::numeric, 1) as avg_safety,
    round(avg(transport_score)::numeric, 1) as avg_transport,
    round(avg(accommodation_score)::numeric, 1) as avg_accommodation,
    round(avg(nighttime_score)::numeric, 1) as avg_nighttime,
    count(*) as report_count,
    max(created_at) as last_reported
  from public.safety_reports
  group by city, country, country_code;

-- Explicit API access. Row level security still decides which rows are visible.
revoke all on all tables in schema public from anon, authenticated;
grant usage on schema public to anon, authenticated;
grant select on public.profiles, public.stories, public.safety_reports,
  public.city_safety_scores, public.gear_items, public.gear_reviews,
  public.trip_plans, public.story_likes to anon, authenticated;
grant select on public.encounters to authenticated;
grant insert, update on public.profiles to authenticated;
grant insert, update, delete on public.stories, public.trip_plans, public.encounters to authenticated;
grant insert on public.safety_reports, public.gear_reviews to authenticated;
grant insert, delete on public.story_likes to authenticated;

-- Trigger function only; never callable through the API.
revoke execute on function public.handle_new_user() from public, anon, authenticated;
