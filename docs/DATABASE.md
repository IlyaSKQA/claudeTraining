# Database design

PostgreSQL (Supabase-compatible). The **sync tool** is the only writer; it does a
**full refresh** inside one transaction. The **Flutter app** only reads, and only
through the views at the bottom of this document.

## Entity-relationship diagram

```mermaid
erDiagram
    app_user ||--o{ test_cycle      : owns
    app_user ||--o{ test_case       : owns
    app_user ||--o{ jira_issue      : reports
    test_cycle ||--o{ test_execution : has
    test_case  ||--o{ test_execution : has
    test_case  ||--o{ test_step      : has
    test_case  ||--o{ tc_issue_link  : links
    jira_issue ||--o{ tc_issue_link  : links

    app_user {
      bigint id PK
      text   jira_account_id
      text   display_name
      text   email
    }
    test_cycle {
      bigint id PK
      text   zephyr_id
      text   name
      bigint owner_id FK
      timestamptz created_on
    }
    test_case {
      bigint id PK
      text   zephyr_key
      text   name
      bigint owner_id FK
      bigint estimated_time_ms
      text   status_name
    }
    test_step {
      bigint id PK
      bigint test_case_id FK
      int    step_index
    }
    test_execution {
      bigint id PK
      bigint test_case_id FK
      bigint test_cycle_id FK
      text   status_name
    }
    jira_issue {
      bigint id PK
      text   jira_key
      text   issue_type
      bool   is_resolved
      bigint reporter_id FK
    }
    tc_issue_link {
      bigint test_case_id PK,FK
      bigint jira_issue_id PK,FK
    }
```

## How the spec maps to the model

| Spec term | Stored as |
|---|---|
| Test Suite (TS) | `test_cycle` |
| Test Case (TC) | `test_case` + `test_step` |
| Number of runs (per TS or TC) | `count(*)` over `test_execution` |
| TSs associated with a TC | distinct `test_cycle` reachable through that TC's `test_execution` rows |
| Linked stories/tasks/sub-tasks (the broken link) | `tc_issue_link` -> `jira_issue` |
| Author | `app_user` (a Jira account) |

## Tables

- **app_user** — one row per Jira account seen on a cycle/case owner or an issue reporter/assignee.
- **test_cycle** — a Zephyr Test Cycle ("TS"). `owner_id` is the author.
- **test_case** — a Zephyr Test Case. `estimated_time_ms` is the "time it takes to run"; `status_name` is its latest status.
- **test_step** — ordered steps for a case (`step_index`).
- **test_execution** — one row per run; also the **bridge** that connects a cycle and a case.
- **jira_issue** — Story / Task / Sub-task etc. `is_resolved` = status category `done` OR a resolution date exists.
- **tc_issue_link** — the many-to-many link the migration broke.

## Views (what the app reads)

| View | Screen | Returns |
|---|---|---|
| `v_test_cycle_summary` | Suite list | name, run count, test-case count |
| `v_test_cycle_header` | Suite detail header | name, created date, owner (author) |
| `v_cycle_test_case` | Suite detail table | per-case run count + array of TSs + array of linked issues |
| `v_cycle_test_step` | Suite detail steps | every step of every case in the cycle |
| `v_test_case_detail` | Case detail | run time, status, TSs it appears in, linked issues |
| `v_author_profile` | Author profile | the four counts |

## Access control (Supabase vs plain PostgreSQL)

The final block of `db/schema.sql` creates the read-only `anon` policies used by
Supabase. It is wrapped in a guard that first checks whether the `anon` role
exists, so the **same file also runs unchanged on a plain PostgreSQL server**
(local or Docker), where that role is absent. Without the guard, Docker startup
failed with `role "anon" does not exist`.

For the `postgres`, `azure_postgres` and Docker setups the app never connects to
the database directly - the `api/` service does, and it keeps the credentials
server-side.

## Issue-type mapping (configurable)

Defined **only** inside `v_author_profile` so it is trivial to change:

- **Feature request** = issue type `Story`
- **Task card** = issue type `Task` or `Sub-task`
- **Created** = the user is the issue's reporter
- **Completed** = created by the user **and** resolved

To change the mapping, edit the `filter (where lower(issue_type) ...)` clauses in
`db/schema.sql` and re-run that view definition in the Supabase SQL editor.

---

## Кто и как читает базу

| Кто читает | Каким способом | Когда используется |
|---|---|---|
| Приложение (Flutter) | напрямую через Supabase PostgREST | `database: supabase` |
| Приложение (Flutter) | через сервис `api/` | `postgres-local`, `postgres-docker`, `postgres-azure`, `cloudflare` |
| Чат-бот | через сервис `api/` | любой вариант с настоящей базой |
| Приложение (Flutter) | без базы, данные в памяти | `database: fake` |

Браузеру нельзя давать прямой доступ к PostgreSQL, поэтому для всех вариантов
кроме Supabase используется сервис `api/`: он выполняет только `SELECT`
по представлениям и отдаёт результат постранично.

## Постраничность

Все списки читаются с `limit`/`offset` и отдельным запросом `count(*)`:

* сервис `api/` возвращает `{items, page, pageSize, totalItems, totalPages}`;
* Supabase-адаптер получает общее количество из заголовка `Content-Range`
  (запрос отправляется с `Prefer: count=exact`).

Размер страницы задаётся один раз в `config/stack.json` (`ui.pageSize`) и
попадает во все части системы, включая чат-бота.
