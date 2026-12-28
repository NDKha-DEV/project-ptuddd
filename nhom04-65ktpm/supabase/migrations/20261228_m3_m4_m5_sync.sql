-- Đồng bộ dữ liệu học tập M3, M4, M5. Chạy lại nhiều lần vẫn an toàn.
begin;

create table if not exists public.exercise_attempts (
  user_id      uuid not null default auth.uid() references auth.users (id) on delete cascade,
  id           text not null,
  exercise_id  text not null,
  set_id       text not null,
  skill        text not null check (skill <> ''),
  score_percent integer not null check (score_percent between 0 and 100),
  started_at   timestamptz not null,
  completed_at timestamptz not null,
  payload      jsonb not null,           -- ExerciseAttempt.toJson()
  primary key (user_id, id),
  check (completed_at >= started_at)
);
create index if not exists exercise_attempts_user_time
  on public.exercise_attempts (user_id, completed_at desc);

create table if not exists public.study_sessions (
  user_id      uuid not null default auth.uid() references auth.users (id) on delete cascade,
  id           text not null,
  started_at   timestamptz not null,
  completed_at timestamptz not null,
  planned_minutes integer not null check (planned_minutes in (30, 45, 60)),
  segments     jsonb not null,           -- [{"start": "...", "end": "..."}] khi đồng hồ chạy
  primary key (user_id, id),
  check (completed_at >= started_at),
  check (jsonb_typeof(segments) = 'array')
);
create index if not exists study_sessions_user_time
  on public.study_sessions (user_id, started_at desc);

create table if not exists public.learning_states (
  user_id        uuid primary key default auth.uid() references auth.users (id) on delete cascade,
  plan           jsonb,
  assessment     jsonb,
  saved_tour_ids text[] not null default '{}',
  version        integer not null default 1,
  updated_at     timestamptz not null default now()
);

alter table public.exercise_attempts enable row level security;
alter table public.study_sessions    enable row level security;
alter table public.learning_states   enable row level security;

revoke all on public.exercise_attempts, public.study_sessions, public.learning_states
  from anon, authenticated;
grant select, insert         on public.exercise_attempts to authenticated;
grant select, insert, delete on public.study_sessions    to authenticated;
grant select, insert, update on public.learning_states   to authenticated;

drop policy if exists attempts_select_own on public.exercise_attempts;
create policy attempts_select_own on public.exercise_attempts
  for select to authenticated using (auth.uid() = user_id);
drop policy if exists attempts_insert_own on public.exercise_attempts;
create policy attempts_insert_own on public.exercise_attempts
  for insert to authenticated with check (auth.uid() = user_id);

drop policy if exists sessions_select_own on public.study_sessions;
create policy sessions_select_own on public.study_sessions
  for select to authenticated using (auth.uid() = user_id);
drop policy if exists sessions_insert_own on public.study_sessions;
create policy sessions_insert_own on public.study_sessions
  for insert to authenticated with check (auth.uid() = user_id);

drop policy if exists sessions_delete_own on public.study_sessions;
create policy sessions_delete_own on public.study_sessions
  for delete to authenticated using (auth.uid() = user_id);

drop policy if exists states_select_own on public.learning_states;
create policy states_select_own on public.learning_states
  for select to authenticated using (auth.uid() = user_id);
drop policy if exists states_insert_own on public.learning_states;
create policy states_insert_own on public.learning_states
  for insert to authenticated with check (auth.uid() = user_id);
drop policy if exists states_update_own on public.learning_states;
create policy states_update_own on public.learning_states
  for update to authenticated using (auth.uid() = user_id) with check (auth.uid() = user_id);

commit;