# Solo Completion Plan — progress tracker

> Central tracker for finishing the DBA project solo (James). Update after every phase.
> Target design: [DBA_REDEVELOPMENT_HANDOFF.md](DBA_REDEVELOPMENT_HANDOFF.md).
> Previous state: [SESSION_HANDOFF.md](SESSION_HANDOFF.md) (2026-12-11; superseded by this file for current status).
> Grading: correctness 30 % · requirements 30 % · UI 20 % · DB design 20 %.
> Submission document must contain: title page, background, **ERD**, data dictionary, queries, UI screenshots.

**Last updated:** 2026-12-12 · **Current phase:** 2 (views, routines, triggers)

---

## 1. Verified status

| Item | Verified state |
|---|---|
| Repo / branch | `shousrn/tara-pangasinan-dba`, branch `dba/v2-database` (remote `dba` in James's checkout). Started from `6e233ed`. |
| Push access | `jamsSpiral` has **read-only** access. Push needs collaborator access from Shouma or a fork + PR. Nothing pushed yet. |
| DB server | XAMPP 8.2.12 → **MariaDB 10.4.32 on port 3307** (MySQL 8 service `MySQL80` owns 3306 on this machine; untouched). |
| Web server | XAMPP Apache 2.4.58 + PHP 8.2.12, repo served at `http://localhost/tara-pangasinan/` via [setup/httpd-tara.conf.example](setup/httpd-tara.conf.example). |
| Schema + seeds | 29 tables, seeds 02–05 build cleanly. `verify.sql`: **30/30 PASS** (the old handoff's "23" was a miscount). |
| Live app | Page shells load (200). Every API call fails (500) because `api/*.php` still queries v1 tables → Phase 4. |
| HTTP lockdown | `sql/`, `config/`, `includes/`, `docs/`, `scripts/` return **403** (verified). |

## 2. Machine-local setup (outside git) on James's PC

- `C:\xampp\mysql\bin\my.ini`: `port=3307` in `[client]` and `[mysqld]` (backup `my.ini.bak`).
- `C:\xampp\mysql\my.ini` (new): `[client] port=3307, protocol=TCP, default-character-set=utf8mb4`. Needed because XAMPP's `mysql.exe` does **not** read `bin\my.ini`; without it the client silently connects to MySQL 8 on 3306.
- `C:\xampp\phpMyAdmin\config.inc.php`: `port = '3307'` (backup `.bak`).
- `C:\xampp\apache\conf\extra\httpd-tara.conf` + `Include` line at the end of `httpd.conf` (backup `httpd.conf.bak`).
- `config/database.php` (git-ignored): copied from the example, `port => 3307`.

Rebuild: `powershell -ExecutionPolicy Bypass -File scripts\build-db.ps1 -Force` (reads the port from `config/database.php`).

## 3. Phases

| # | Phase | Status | Acceptance |
|---|---|---|---|
| 1 | Environment & baseline | ✅ Done | Build script works; verify 30/30; 403s verified |
| 2 | Views, routines, triggers (`06`–`08`) | ⏳ Next | Views return rows; CALLs work; past-date booking → 1644; illegal status change → 1644; cancel sets `cancelled_at`; audit rows written without password data |
| 3 | Security (`09_security.sql`, `db_errors.php`, `@app_user_id`, CORS removal) | ☐ | `SHOW GRANTS` per handoff §4.9; `tara_app` DELETE spot → 1142; `tara_report` SELECT `password_hash` → 1143; app runs as `tara_app` |
| 4 | API migration to v2 + new endpoints + `scripts/test-api.ps1` | ☐ | Every endpoint passes; DB effects checked |
| 5 | Frontend: Towns pages, navbar, breadcrumbs, filters | ☐ | Home → Towns → Town → Spot → review/save/book/cancel in browser, desktop + mobile, no console errors |
| 6 | Query pack `04`–`09` + finish `01`–`03`, real output in `03-QUERY-PACK.md` | ☐ | Fresh build + pack run twice → identical output |
| 7 | Testing, performance, backup/restore scripts, fresh-clone test | ☐ | Restore into `tara_pangasinan_restore` passes verify |
| 8 | Docs: ERD, data dictionary, security, backup, install, demo script, final report + screenshots | ☐ | All criteria-doc sections present and accurate |

## 4. Known issues / backlog

| # | Issue | Fix in |
|---|---|---|
| 1 | `01_crud.sql` shows the AUTO_INCREMENT id of a rolled-back insert (doc says 15; any re-run without a server restart gives 16, 17…). AUTO_INCREMENT is not transactional. | Phase 6: don't print the generated id, or explain it as a demo of exactly this |
| 2 | `03-QUERY-PACK.md` column padding differs from real client output in a few tables (values identical). | Phase 6: regenerate from captured output |
| 3 | `.htaccess` still sends `Access-Control-Allow-Origin: *` (handoff finding #24) and uses `<IfModule mod_php.c>` (XAMPP 8 module is `php_module`, so `display_errors Off` there never applied). | Phase 3 |
| 4 | `verify.sql` hard-codes `USE tara_pangasinan`, so it can't verify a restored copy under another name. | Phase 7 |
| 5 | `data/spots.json` is web-readable (public catalog text only, no secrets). | Leave; note in security doc |

## 5. Decisions

| Date | Decision | Why |
|---|---|---|
| 2026-12-12 | XAMPP MariaDB on port 3307, not MySQL 8 | Matches the team target (10.4.32) exactly; leaves the existing MySQL 8 data untouched |
| 2026-12-12 | Work in the existing checkout with a `dba` remote | Clean tree; keeps the session folder; `origin` (teammate fork) left as is |
| 2026-12-12 | Content candidates deferred | Optional per handoff §12.3; required work first |

## 6. Validation log

| Date | What | Result |
|---|---|---|
| 2026-12-12 | `scripts/build-db.ps1 -Force` on MariaDB 10.4.32 | 00–05 ok, verify **30 PASS / 0 FAIL** |
| 2026-12-12 | `queries/01–03` vs `03-QUERY-PACK.md` | `02_joins` identical; `01`, `03` same values (see backlog 1–2); Q04 fails with 1451 as intended |
| 2026-12-12 | HTTP: `home.html` 200; `sql/…`, `config/database.php`, `docs/…`, `includes/db.php`, `scripts/…` | 200 / all 403 |
| 2026-12-12 | `api/spots/list.php` | 500, body empty (no SQL leaked); log: table `spots` doesn't exist → expected until Phase 4 |

## 7. Next action

Phase 2: write `sql/06_views.sql`, `07_routines.sql`, `08_triggers.sql` per handoff §4.6–4.8, add checks to `verify.sql`, rebuild, commit.
