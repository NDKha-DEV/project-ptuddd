revoke all on table public.profiles from anon;
revoke all on table public.profiles from authenticated;
revoke all on table public.profiles from service_role;

grant select, insert, update on table public.profiles to authenticated;

do $$
begin
  if not exists (
    select 1
    from pg_constraint
    where conrelid = 'public.profiles'::regclass
      and conname = 'profiles_daily_goal_minutes_positive'
  ) then
    alter table public.profiles
      add constraint profiles_daily_goal_minutes_positive
      check (daily_goal_minutes > 0);
  end if;
end $$;
