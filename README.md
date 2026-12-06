# JobHunter

A small, local job-search tracker written in plain CFML. Keep track of the jobs you are
interested in, their status, the resume / cover-letter versions you used for each, and the
keywords from each posting.

* **Engine:** Adobe ColdFusion 2025 via [CommandBox](https://commandbox.ortusbooks.com/)
* **Database:** [H2](https://h2database.com/) embedded (a single file under `db/`, no server, no credentials)
* **Front end:** server-rendered CFML + one CSS file. No framework, no build step.
* **Runs on:** `http://127.0.0.1:8585/` (localhost only)

## Features

* Job list with status, company, role, date applied and a link to the posting; filter and search
* Add / edit / delete a job (server-side validation, CSRF token on every POST)
* **Materials:** attach a file from the `files/` folder to a job with a type (resume, cover letter, other), version and notes
* **Keywords:** add terms from the posting and toggle whether each is *matched* in your resume
* Tables are created automatically on first start (`db/schema.sql`, idempotent)

## Prerequisites

1. **CommandBox** 6.x &mdash; <https://commandbox.ortusbooks.com/setup/installation> (on Windows the installer can add it to `PATH`).
2. **Java 17 or 21.** `server.json` asks CommandBox for `openjdk21_jre`, so CommandBox downloads its own
   Java for the server on first start and you do not need Java on `PATH` for that. A JDK/JRE is only needed
   if CommandBox itself requires one (the "with JRE" CommandBox download includes it).
3. Internet access on the first start (CommandBox downloads Adobe ColdFusion 2025 and the JRE; later starts are offline).

> **Adobe ColdFusion licence:** CommandBox starts Adobe CF in its free **Developer Edition** mode
> (limited to 2 client IP addresses, which is fine for localhost use). It is for development, not production.

## Windows quick start

```bat
cd C:\web\JobHunter
box install
box server start
```

`box install` has no dependencies yet, but running it is harmless and keeps the standard CommandBox workflow
(future dependencies will go in `box.json`). `box server start` downloads ColdFusion 2025 the first time
(a few minutes), starts it on port **8585** and opens your browser.

Other commands:

```bat
box server stop
box server restart
box server log
```

If `box` is not recognised, call it by full path, e.g. `C:\CommandBox\box.exe server start`.

## Configuration

| File | Purpose |
| --- | --- |
| `box.json` | Package metadata |
| `server.json` | Engine (`adobe@2025`), port `8585`, bind address `127.0.0.1`, Java version, extra JDBC jars (`app.libDirs` = `./lib`), blocked URL prefixes |
| `.cfconfig.json` | ColdFusion settings applied on every server start: the `jobhunter` datasource and the admin password |
| `lib/h2-*.jar` | H2 JDBC driver (loaded because of `app.libDirs`) |
| `db/schema.sql` | Table definitions (idempotent; run by `Application.cfc` on start) |

### Database

H2 is used in embedded file mode: `jdbc:h2:file:./db/jobhunter`. The relative path is resolved against the
project folder when started with `box server start` from the project root, so the data lives in
`db/jobhunter.mv.db`. To back it up, stop the server and copy that file. To start over, stop the server and delete `db/jobhunter.*`.

H2 was chosen over SQLite because it is a pure-Java JDBC driver that works with Adobe CF's "Other" datasource
type without native libraries, supports real foreign keys and `BOOLEAN`, and needs no server or credentials.
(The datasource user is `sa` with an empty password; the database is a local file and is not exposed over a network port.)

Tables: `jobs`, `materials` (FK to jobs), `keywords` (FK to jobs). Deleting a job deletes its materials and keywords.

### Credentials / dev defaults

* **ColdFusion Administrator** (`http://127.0.0.1:8585/CFIDE/administrator/`): password is set to
  `jobhunter-dev` by `adminPassword` in `.cfconfig.json`. This is a development default for a localhost-only
  server &mdash; change it there if you share the machine. The first admin login may still walk you through
  ColdFusion's setup/lockdown screens.
* The app itself has no login; it is a single-user local tool. Do not expose port 8585 to a network.

## Using it

1. Copy your documents (resume, cover letter, saved postings) into the `files/` folder.
2. Open the app, click **+ Add job**, fill in the details and save.
3. On the job page, use **Materials** to attach a file from `files/`, and **Keywords** to track posting terms.

## Project layout

```
JobHunter/
  Application.cfc        app settings, startup (creates tables), ?reinit=1
  index.cfm              job list
  job.cfm                add/edit job + materials + keywords (all POST actions)
  download.cfm           serves a file attached to a job
  includes/              header, footer, view helper functions
  model/                 Database, JobService, MaterialService, KeywordService, FileService
  assets/style.css       styles
  db/schema.sql          idempotent schema (db/jobhunter.mv.db is created at runtime, git-ignored)
  files/                 your documents (git-ignored except .gitkeep and README.md)
  lib/h2-*.jar           H2 JDBC driver
  box.json  server.json  .cfconfig.json
```

### Reinitialising

Open `http://127.0.0.1:8585/?reinit=1` to rebuild the application scope and re-run `db/schema.sql`
(localhost requests only). It never drops data.

### Security notes

All SQL values are bound as typed parameters (`queryExecute` params are the script form of `<cfqueryparam>`),
all output goes through `encodeForHTML`, POSTs carry a per-session CSRF token, only files that really exist in
`files/` can be attached or downloaded, and `/files`, `/db`, `/model` and `/lib` are blocked from direct web access.

## Troubleshooting

* **"No suitable driver available for jobhunter"** &mdash; the H2 jar in `lib/` was not loaded. Run `box server restart --force` and make sure `app.libDirs` is `./lib` in `server.json`.
* **Port 8585 in use** &mdash; change `web.http.port` in `server.json`.
* **Start over with a clean engine** &mdash; `box server forget` then `box server start`.

## License

MIT &mdash; see [LICENSE](LICENSE). The bundled H2 driver is licensed under the MPL 2.0 / EPL 1.0
(see <https://h2database.com/html/license.html>).
