-- =====================================================================
-- Optional demo data so you can see every screen + every empty-state
-- WITHOUT a live Zephyr/Jira connection. Run AFTER schema.sql.
-- The real sync tool does a full refresh and will overwrite this.
-- =====================================================================

insert into app_user (id, jira_account_id, display_name, email) values
  (1, 'acc-anna',  'Anna Author',  'anna@example.com'),
  (2, 'acc-bret',  'Bret Builder', 'bret@example.com')
on conflict (id) do nothing;

insert into test_cycle (id, zephyr_id, zephyr_key, name, project_key, owner_id, created_on) values
  (1, 'z-cyc-1', 'PROJ-R1', 'Regression Suite', 'PROJ', 1, '2026-01-10T09:00:00Z'),
  (2, 'z-cyc-2', 'PROJ-R2', 'Smoke Suite',      'PROJ', 2, '2026-02-01T09:00:00Z')
on conflict (id) do nothing;

insert into test_case (id, zephyr_id, zephyr_key, name, project_key, owner_id, created_on, estimated_time_ms, status_name) values
  (1, 'z-tc-1', 'PROJ-T1', 'Login with valid credentials',   'PROJ', 1, '2026-01-05T10:00:00Z', 120000, 'Passed'),
  (2, 'z-tc-2', 'PROJ-T2', 'Login with invalid password',    'PROJ', 1, '2026-01-06T10:00:00Z', 90000,  'Failed'),
  (3, 'z-tc-3', 'PROJ-T3', 'Orphaned case (links lost)',     'PROJ', 2, '2026-01-07T10:00:00Z', null,   'Blocked')
on conflict (id) do nothing;

insert into test_step (id, test_case_id, step_index, description, expected_result) values
  (1, 1, 1, 'Open the login page',          'Login form is visible'),
  (2, 1, 2, 'Enter valid email + password', 'Fields accept input'),
  (3, 1, 3, 'Click Sign In',                'User lands on dashboard'),
  (4, 2, 1, 'Open the login page',          'Login form is visible'),
  (5, 2, 2, 'Enter wrong password',         'Inline error is shown'),
  (6, 3, 1, 'Open the login page',          'Login form is visible')
on conflict (id) do nothing;

-- TC1 runs in BOTH cycles; TC2 only in cycle 1; TC3 only in cycle 1.
insert into test_execution (id, zephyr_id, test_case_id, test_cycle_id, status_name, executed_on, execution_time_ms) values
  (1, 'z-ex-1', 1, 1, 'Passed', '2026-01-11T11:00:00Z', 118000),
  (2, 'z-ex-2', 1, 2, 'Passed', '2026-02-02T11:00:00Z', 121000),
  (3, 'z-ex-3', 2, 1, 'Failed', '2026-01-11T11:30:00Z', 95000),
  (4, 'z-ex-4', 3, 1, 'Blocked','2026-01-11T12:00:00Z', null)
on conflict (id) do nothing;

insert into jira_issue (id, jira_key, issue_type, summary, status, is_resolved, reporter_id, assignee_id, resolved_on) values
  (1, 'PROJ-100', 'Story',    'User authentication epic', 'Done',        true,  1, 1, '2026-01-20T00:00:00Z'),
  (2, 'PROJ-101', 'Task',     'Wire up login endpoint',   'In Progress', false, 1, 2, null),
  (3, 'PROJ-102', 'Sub-task', 'Add password validation',  'Done',        true,  2, 2, '2026-01-25T00:00:00Z'),
  (4, 'PROJ-103', 'Story',    'Reporting dashboard',      'To Do',       false, 1, 1, null)
on conflict (id) do nothing;

-- TC1 -> Story PROJ-100 + Task PROJ-101 ; TC2 -> Sub-task PROJ-102 ; TC3 -> NONE.
insert into tc_issue_link (test_case_id, jira_issue_id) values
  (1, 1), (1, 2), (2, 3)
on conflict do nothing;

-- keep sequences ahead of the manual ids
select setval('app_user_id_seq',       (select max(id) from app_user));
select setval('test_cycle_id_seq',      (select max(id) from test_cycle));
select setval('test_case_id_seq',       (select max(id) from test_case));
select setval('test_step_id_seq',       (select max(id) from test_step));
select setval('test_execution_id_seq',  (select max(id) from test_execution));
select setval('jira_issue_id_seq',      (select max(id) from jira_issue));
