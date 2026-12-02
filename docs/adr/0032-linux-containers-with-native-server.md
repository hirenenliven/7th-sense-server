# 32. Database, queue and web front in Linux containers, server native on Windows

Date: 2026-12-01

## Status

Proposed. Supersedes [0031](0031-windows-container-deployment.md).

## Context

[0031](0031-windows-container-deployment.md) put every part in Windows containers. In practice:

- There are no official Windows images for PostgreSQL + TimescaleDB, nginx, Node.js or RabbitMQ, so each needed a custom Dockerfile that downloads from vendor sites. The first build takes 20 to 40 minutes, the images are about 5 GB, and a version removed from a vendor site breaks the build.
- Windows containers need Windows Pro/Enterprise, Hyper-V and an administrator (all-users) install of Docker Desktop. A per-user install refuses them ("windows containers have been disabled for this installation"), so a PC that already runs Docker Desktop could not use 0031 without reinstalling.
- Official Linux images exist for every part except the server: `timescale/timescaledb:2.30.1-pg18` (PostgreSQL 18.6 + TimescaleDB 2.30.1, the versions of the dump), `rabbitmq:4-management` and `nginx`.

The server collects CNC/FOCAS data through `Lib\CncCommunication.dll` and its DLLs, which are 32-bit Windows code loaded only by a `GOARCH=386` Windows build (`internal/cnc/dll_windows_386.go`). In a Linux build `cnc.LoadDriver` returns `ErrNotSupported` and CNC collection is skipped. The PLC reader (OPC UA, `gopcua`) is pure Go and would run anywhere. Both are needed.

## Decision

- **Linux containers on Docker Desktop (WSL 2), official images only, no Dockerfiles of our own** (`../docker-compose.yml` in the workspace folder):
  - `db`: `timescale/timescaledb:2.30.1-pg18`. On the first start with an empty `pgdata` volume it creates the database from the init SQL (below).
  - `rabbitmq`: `rabbitmq:4-management`, the major version the queue was built with (ADR 0024).
  - `web`: `nginx:1.30-alpine` serves the client's `dist\` (bind mount) and forwards `/api`, `/api-docs`, `/mode-chart`, `/health` and the Socket.IO WebSocket to the server at `host.docker.internal:${PORT}`, keeping the browser's `Host` for the CSRF check (`../docker/web/default.conf.template`).
- **The server runs on Windows as the 32-bit `server.exe`** (`GOARCH=386`), with `Lib\` next to it and `data\server` as its working folder (logs, uploads, certificates). It connects to the containers through their host ports (`DB_HOST=localhost`, `DB_PORT=5433`, `RABBITMQ_URL=...@localhost:5673/`).
- **New databases** start from one file, `migrations/7th-sense-init.sql`: a `pg_dump` of the structure as of the newest migration, the shared master data and the login superadmin / password123, no customer data. `../docker/db-init/10-init-7th-sense.sh` loads it on an empty volume; `7th-sense.ps1 init-sql` adds new numbered migrations to it, and `release` refuses while it lags. Each database lists the migration files it has had in `schema_changes` (filled up to the init file's level when it is created). `7th-sense.ps1 update` and `migrate` run the files not listed, in name order, each once, after a `pg_dump` backup to `data\backups\`, and stop at the first failure without starting `server.exe`. The files run as written (they hold their own transactions; some, like `VACUUM`, can't run inside one). No migration library: a list of file names and a loop are enough for one database per PC.
- **Releases** are one image, `ghcr.io/hirenenliven/7thsense:<version>` (`../docker/release/Dockerfile`), that only carries the files: `server.exe` + `Lib\`, `dist\`, the init SQL and migrations, compose / nginx files and `7th-sense.ps1`. `docker run ... -v <folder>:/out` copies them out; `7th-sense.ps1 install` sets up a PC (`.env` from `.env.example` with default passwords, firewall rule, start at log-in) and `update <version>` swaps the files and restarts, keeping `.env`, `data\` and the database.
- One workspace `.env` holds the values for compose and for `server.exe`. `../7th-sense.ps1` builds (`server.exe` and `dist\`), starts and stops both halves, and makes and installs releases.
- Host ports avoid the development setup on the same PC: database 5433, RabbitMQ 5673 / 15673, server 8090 (the dev server keeps 8080 and its own `.env`).
- No server code changed.

## Alternatives considered

- **All Windows containers (0031).** Everything in Docker, but every image is custom, slow to build and large, and it needs an admin Docker install with Hyper-V.
- **All Linux containers, server too.** Simplest, but CNC/FOCAS collection is lost because the DLLs can't load on Linux.
- **Custom images for the client.** A `node` build stage + `nginx` image would make the client self-contained, but `dist\` is already built on the development PC and is copied with the release, so the official `nginx` image with a bind mount is enough.

## Consequences

- Docker Desktop with the default Linux engine is enough. Windows Home works for the containers. `server.exe` needs the Microsoft Visual C++ Redistributable **x86** on the PC for the CNC DLLs.
- `server.exe` is not a container: it doesn't restart by itself after a crash or reboot. It is started by `7th-sense.ps1 start` (a Windows service or a scheduled task can be added later).
- `7th-sense.ps1 stop` ends `server.exe` with `Stop-Process`, not a graceful shutdown. Queued telemetry is safe in RabbitMQ; an open batch is written again after the restart.
- The dev server and the Docker setup on the same PC both collect from the same machines if both run; run one at a time.
- Windows Firewall must allow `server.exe` to accept connections from Docker Desktop (the first start shows a prompt). Only the web port needs to be open to the network.
- 0031's files stay in the tree unused: `../docker-compose.windows.yml`, `Dockerfile`, `.dockerignore`, `../7th-sense-client/Dockerfile`, `../docker/db/`, `../docker/rabbitmq/`.
