-- ============================================================
-- SOLOFTS — Reliable, private usernames at signup
-- Run AFTER 002_seed_data.sql. Safe to run more than once.
--
-- Before: username = the part of the email before "@".
--   * Two people sharing it (priya@gmail.com / priya@yahoo.com) hit the
--     unique constraint, which made the second signup fail.
--   * Profiles are publicly readable, so it exposed part of the email.
-- After: username = first name + random suffix, e.g. "priya_3f9a1c2b".
-- Existing profiles are not changed.
-- ============================================================
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public
as $$
declare
  base      text;
  candidate text;
begin
  base := lower(regexp_replace(
    split_part(trim(coalesce(new.raw_user_meta_data->>'full_name', '')), ' ', 1),
    '[^a-zA-Z0-9]', '', 'g'));
  base := coalesce(nullif(left(base, 20), ''), 'traveler');

  loop
    candidate := base || '_' || substr(replace(gen_random_uuid()::text, '-', ''), 1, 8);
    exit when not exists (select 1 from public.profiles where username = candidate);
  end loop;

  insert into public.profiles (id, username, full_name, avatar_url)
  values (
    new.id,
    candidate,
    nullif(trim(new.raw_user_meta_data->>'full_name'), ''),
    new.raw_user_meta_data->>'avatar_url'
  )
  on conflict (id) do nothing;

  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute procedure public.handle_new_user();
