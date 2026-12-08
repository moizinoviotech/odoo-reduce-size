# Reduced Odoo build (fully standalone, portable, port 8090)

This folder is a **completely self-contained** size-reduced copy of the project.
It carries **everything it needs**: Odoo code, its own Python 3.12 runtime
(`python312\`), its own PostgreSQL 16 (`pgsql\`), its own database cluster
(`pgdata\`), its own database (`odoo_reduce`), filestore and base URL (8090).
It does not depend on the original `Desktop\odoo` folder or any machine-wide
Python/PostgreSQL installation.

| Component | Value |
|---|---|
| Odoo port | **8090** (`http://127.0.0.1:8090`) |
| PostgreSQL | own cluster, port **5434**, data in `pgdata\` |
| Database | **`odoo_reduce`** (only) |
| Python | bundled `python312\` (3.12.10), used by `.venv` |
| Base URL | `http://127.0.0.1:8090` (frozen in DB) |

## Size

| Item | Size |
|---|---|
| App code (vendor, custom-addons, data, .venv) | ~546 MB |
| `python312` (portable Python) | 145 MB |
| `pgsql` (portable PostgreSQL 16) | 125 MB |
| `pgdata` (own database cluster) | ~123 MB |
| **Folder total** | **~816 MB** |

The 500-600 MB target applied to the app itself (~546 MB). The extra ~270 MB
is the portable Python + PostgreSQL runtimes required to run on a machine with
nothing installed.

## What was removed
- All **non-English translations** (`*.po` for ~57 languages) — kept English + `*.pot`.
- Module **test suites** (`tests/`, `static/tests/`) and JavaScript **`.map`** files.
- **33 of 34 design themes**: kept only `theme_bistro` (218.6 MB → 8.1 MB).
- Unused filestores (`odoopc`, `odoo_demo`, `trial_template`) and `__pycache__`.

## Run on this machine

```powershell
.\RUN_ALL.cmd
```

or double-click `start-8090.cmd`. Then open **http://127.0.0.1:8090**.

Stop everything with `stop-all.cmd`.

## Deploy on another Windows machine (remote desktop)

See **`DEPLOY-REMOTE.md`**. Short version:

```powershell
git clone --depth 1 https://github.com/moizinoviotech/odoo-reduce-size.git C:\odoo-reduce-size
cd C:\odoo-reduce-size
powershell -ExecutionPolicy Bypass -File setup-remote.ps1
```

`setup-remote.ps1` re-points `.venv` at the bundled Python, starts PostgreSQL
on 5434 and Odoo on 8090. Nothing needs to be installed.

> Run as a normal user, **not** as Administrator (PostgreSQL refuses to run
> elevated on Windows).

## Login

- `http://127.0.0.1:8090/web/login` (database `odoo_reduce`)
- Superuser: `moiz@inoviotech.com` / `admin` — change after first login.

## Configuration (`odoo.conf`)
- `db_host = 127.0.0.1`, `db_port = 5434`
- `db_user = odoo`, `db_password = 1234` (local trust auth)
- `db_name = odoo_reduce`, `data_dir = data`
- `http_port = 8090`, `http_interface = 127.0.0.1`
- `workers = 0`, started with `--max-cron-threads=0` (cron off)

## Files
| File | Purpose |
|---|---|
| `RUN_ALL.cmd` / `RUN_ALL.ps1` | Start PostgreSQL (5434) + Odoo (8090) |
| `start-8090.cmd` | Same + opens the browser |
| `start-backend.cmd` | Same, console variant |
| `start-db.cmd` | PostgreSQL only |
| `stop-all.cmd` | Stop Odoo + PostgreSQL |
| `setup-remote.ps1` | One-time portable setup on a new machine |
| `DEPLOY-REMOTE.md` | Remote-desktop deployment guide |

## Known limitations
- Trial creation ("Start" on `/trial`) uses the original demo server on 8070,
  which is not part of this package. Viewing the 45-app trial page works.
- Cron is disabled (`--max-cron-threads=0`); scheduled actions don't run.
- `.env` (OpenAI key) is not in git; AI builder features need it.
- `odoo-demo.conf`, `odoopc.conf`, `start-demo.cmd` are leftovers of the
  original project and are not used by this copy.

## Verified
- `/`, `/trial`, `/web/login`, `/pricing`, `/my/databases` → HTTP 200
- 0 references/redirects to 8069
- Trial page: 45/45 app icons, 0 broken images, 0 failed requests
- Login + `/my/databases` Connect work on 8090
