-- =====================================================================
-- Zephyr Traceability MVP - PostgreSQL schema (Supabase compatible)
-- Read-only reporting model. Populated by the Dart sync tool.
-- Run this ONCE in the Supabase SQL editor before the first sync.
-- =====================================================================

-- ---------- Core tables --------------------------------------------------

create table if not exists app_user (
  id              bigserial primary key,
  jira_account_id text unique not null,
  display_name    text not null,
  email           text
);

-- A "Test Suite" (TS) in the spec == a Zephyr Test Cycle.
create table if not exists test_cycle (
  id          bigserial primary key,
  zephyr_id   text unique not null,
  zephyr_key  text,
  name        text not null,
  project_key text not null,
  owner_id    bigint references app_user(id),
  created_on  timestamptz
);

create table if not exists test_case (
  id                bigserial primary key,
  zephyr_id         text unique not null,
  zephyr_key        text not null,
  name              text not null,
  project_key       text not null,
  owner_id          bigint references app_user(id),
  created_on        timestamptz,
  estimated_time_ms bigint,        -- "time it takes to run"
  status_name       text           -- passed / failed / blocked / ...
);

create table if not exists test_step (
  id              bigserial primary key,
  test_case_id    bigint not null references test_case(id) on delete cascade,
  step_index      int not null,
  description     text,
  expected_result text,
  unique (test_case_id, step_index)
);

-- One execution == one "run". Also the M:N bridge between cycle and case.
create table if not exists test_execution (
  id                bigserial primary key,
  zephyr_id         text unique not null,
  test_case_id      bigint not null references test_case(id) on delete cascade,
  test_cycle_id     bigint not null references test_cycle(id) on delete cascade,
  status_name       text,
  executed_on       timestamptz,
  execution_time_ms bigint
);

create table if not exists jira_issue (
  id          bigserial primary key,
  jira_key    text unique not null,
  issue_type  text not null,        -- Story / Task / Sub-task / ...
  summary     text,
  status      text,
  is_resolved boolean not null default false,
  reporter_id bigint references app_user(id),
  assignee_id bigint references app_user(id),
  resolved_on timestamptz
);

-- The link that the migration broke (M:N).
create table if not exists tc_issue_link (
  test_case_id  bigint not null references test_case(id) on delete cascade,
  jira_issue_id bigint not null references jira_issue(id) on delete cascade,
  primary key (test_case_id, jira_issue_id)
);

create index if not exists idx_exec_cycle on test_execution(test_cycle_id);
create index if not exists idx_exec_case  on test_execution(test_case_id);
create index if not exists idx_link_case  on tc_issue_link(test_case_id);
create index if not exists idx_step_case  on test_step(test_case_id);

-- ---------- Read views (display shapes consumed by the Flutter app) ------

-- Screen 1: list of test cycles + run count + test-case count.
create or replace view v_test_cycle_summary as
select c.id,
       c.name,
       c.created_on,
       c.owner_id,
       u.display_name as owner_name,
       (select count(*) from test_execution e where e.test_cycle_id = c.id)                       as run_count,
       (select count(distinct e.test_case_id) from test_execution e where e.test_cycle_id = c.id) as test_case_count
from test_cycle c
left join app_user u on u.id = c.owner_id;

-- Screen 2 header: TS author + creation date.
create or replace view v_test_cycle_header as
select c.id,
       c.name,
       c.created_on,
       u.id              as owner_id,
       u.display_name    as owner_name,
       u.jira_account_id as owner_account_id
from test_cycle c
left join app_user u on u.id = c.owner_id;

-- Screen 2 table: one row per test case in a cycle, with aggregated lists.
create or replace view v_cycle_test_case as
select c.id          as cycle_id,
       tc.id         as test_case_id,
       tc.zephyr_key as test_case_key,
       tc.name       as test_case_name,
       tc.created_on as created_on,
       (select count(*) from test_execution e where e.test_case_id = tc.id) as run_count,
       coalesce((select array_agg(distinct cy.name)
                 from test_execution e join test_cycle cy on cy.id = e.test_cycle_id
                 where e.test_case_id = tc.id), '{}')                       as cycle_names,
       coalesce((select array_agg(ji.jira_key order by ji.jira_key)
                 from tc_issue_link l join jira_issue ji on ji.id = l.jira_issue_id
                 where l.test_case_id = tc.id), '{}')                       as issue_keys,
       coalesce((select array_agg(ji.issue_type order by ji.jira_key)
                 from tc_issue_link l join jira_issue ji on ji.id = l.jira_issue_id
                 where l.test_case_id = tc.id), '{}')                       as issue_types,
       coalesce((select array_agg(ji.summary order by ji.jira_key)
                 from tc_issue_link l join jira_issue ji on ji.id = l.jira_issue_id
                 where l.test_case_id = tc.id), '{}')                       as issue_summaries
from test_cycle c
join test_execution e0 on e0.test_cycle_id = c.id
join test_case tc on tc.id = e0.test_case_id
group by c.id, tc.id, tc.zephyr_key, tc.name, tc.created_on;

-- Screen 2 steps: all steps for all TCs in a cycle (order client-side).
create or replace view v_cycle_test_step as
select distinct
       c.id          as cycle_id,
       tc.id         as test_case_id,
       tc.zephyr_key as test_case_key,
       tc.name       as test_case_name,
       s.step_index  as step_index,
       s.description as description,
       s.expected_result as expected_result
from test_cycle c
join test_execution e on e.test_cycle_id = c.id
join test_case tc on tc.id = e.test_case_id
join test_step s on s.test_case_id = tc.id;

-- Screen 3: single test-case detail.
create or replace view v_test_case_detail as
select tc.id                as test_case_id,
       tc.name              as name,
       tc.zephyr_key        as test_case_key,
       tc.estimated_time_ms as run_time_ms,
       tc.status_name       as status,
       coalesce((select array_agg(distinct cy.name)
                 from test_execution e join test_cycle cy on cy.id = e.test_cycle_id
                 where e.test_case_id = tc.id), '{}') as cycle_names,
       coalesce((select array_agg(ji.jira_key order by ji.jira_key)
                 from tc_issue_link l join jira_issue ji on ji.id = l.jira_issue_id
                 where l.test_case_id = tc.id), '{}') as issue_keys,
       coalesce((select array_agg(ji.issue_type order by ji.jira_key)
                 from tc_issue_link l join jira_issue ji on ji.id = l.jira_issue_id
                 where l.test_case_id = tc.id), '{}') as issue_types,
       coalesce((select array_agg(ji.summary order by ji.jira_key)
                 from tc_issue_link l join jira_issue ji on ji.id = l.jira_issue_id
                 where l.test_case_id = tc.id), '{}') as issue_summaries
from test_case tc;

-- Screen 4: author profile.
-- Issue-type mapping lives HERE (easy to change): Story => feature request,
-- Task/Sub-task => task card. "Completed" == issue created by the user and resolved.
create or replace view v_author_profile as
select u.id           as owner_id,
       u.display_name as display_name,
       count(*) filter (where lower(i.issue_type) = 'story')                                  as fr_created,
       count(*) filter (where lower(i.issue_type) in ('task','sub-task','subtask'))           as task_created,
       count(*) filter (where lower(i.issue_type) = 'story' and i.is_resolved)                as fr_completed,
       count(*) filter (where lower(i.issue_type) in ('task','sub-task','subtask') and i.is_resolved) as task_completed
from app_user u
left join jira_issue i on i.reporter_id = u.id
group by u.id, u.display_name;

-- ---------- Read-only access for the Flutter app (anon role) -------------
-- ВАЖНО: этот блок выполняется ТОЛЬКО если в базе есть роль "anon"
-- (она есть в Supabase и отсутствует в обычном PostgreSQL/Docker).
-- Без этой проверки запуск в Docker падал с ошибкой: role "anon" does not exist.
--
-- Замечание по безопасности: ключ anon встроен в веб-приложение и поэтому
-- является публичным. Это допустимо только потому, что данные внутренние
-- и доступ строго «только чтение» (разрешён лишь SELECT).

do $$
declare
  t text;
begin
  if not exists (select 1 from pg_roles where rolname = 'anon') then
    raise notice 'Роль "anon" не найдена — блок политик Supabase пропущен (это нормально для Docker/локальной базы).';
    return;
  end if;

  foreach t in array array['app_user','test_cycle','test_case','test_step',
                           'test_execution','jira_issue','tc_issue_link']
  loop
    execute format('alter table %I enable row level security;', t);
    execute format('drop policy if exists anon_read on %I;', t);
    execute format('create policy anon_read on %I for select to anon using (true);', t);
  end loop;

  execute 'grant usage on schema public to anon';
  execute 'grant select on all tables in schema public to anon';
end $$;
