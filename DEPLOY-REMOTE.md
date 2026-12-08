# Deploy on the remote Windows desktop

Everything is bundled in this repo: Odoo code, Python 3.12 (`python312\`),
PostgreSQL 16 (`pgsql\`), the database cluster (`pgdata\`) and the filestore.
Nothing has to be installed on the remote machine.

## 1. Clone (on the remote desktop)

```powershell
git clone --depth 1 https://github.com/moizinoviotech/odoo-reduce-size.git C:\odoo-reduce-size
cd C:\odoo-reduce-size
```

`--depth 1` keeps the download small (skips old history).

## 2. Run

Double-click **`run.bat`** (or in a terminal):

```powershell
powershell -ExecutionPolicy Bypass -File deploy-run.ps1
```

It finds the installed Python 3.12 and PostgreSQL 16, re-points `.venv` at that
Python, starts the database cluster in `pgdata\` on port **5434** and runs
Odoo on port **8090**.

> Run it as a **normal user**, not as Administrator - PostgreSQL refuses to
> run with administrative privileges on Windows.

## 3. Open

- Website: **http://127.0.0.1:8090**
- Login: **http://127.0.0.1:8090/web/login** (database `odoo_reduce`)
- Superuser: `moiz@inoviotech.com` / `admin` - change this password after login.

## Later starts / stops

- Start everything: `RUN_ALL.cmd` (or `setup-remote.ps1` again - it is idempotent)
- Stop everything: `stop-all.cmd`

## Notes

- Ports **5434** (PostgreSQL) and **8090** (Odoo) must be free.
- The site listens on `127.0.0.1` only (usable from inside the remote desktop).
- `.env` (OpenAI key) is **not** in the repo. AI builder / AI livechat features
  need it - copy it manually if required.
- Trial creation ("Start" on `/trial`) needs the original demo server on 8070,
  which is not part of this package. Viewing the trial page works fine.
- `odoo-demo.conf`, `odoopc.conf` and `start-demo.cmd` are leftovers from the
  original project and are not used by this reduced copy.
