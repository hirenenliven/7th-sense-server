# 31. Deployment in Windows containers on Docker Desktop

Date: 2026-12-01

## Status

Superseded by [0032](0032-linux-containers-with-native-server.md)

## Context

Setting up a PC by hand (Go, Node, PostgreSQL 18 + TimescaleDB, RabbitMQ, the VC++ runtime) is slow, and versions drift between PCs. Docker fixes the versions in files.

The server collects CNC data through `Lib\CncCommunication.dll` and its DLLs. They are 32-bit Windows code, loaded only by a `GOARCH=386` Windows build (`internal/cnc/dll_windows_386.go`). On any other build, `cnc.LoadDriver` returns `ErrNotSupported` and the server runs without CNC collection (`collector.Supervisor.StartCNCDataCollection`). A Linux container can therefore serve the API, but it can't collect CNC data.

Docker Desktop runs either Linux or Windows containers at a time, not both.

## Decision

- All parts run as **Windows containers on Docker Desktop** (Windows 10/11 Pro or Enterprise, Hyper-V isolation), with exact versions pinned in the Dockerfiles:
  - server (`Dockerfile`): built with `golang:1.27.4-windowsservercore-ltsc2022`, `GOARCH=386`, `CGO_ENABLED=0`; runs on Server Core `10.0.20348.5873` (WoW64 for 32-bit, which Nano Server lacks) with the VC++ x86 runtime and `Lib\`.
  - client (`../7th-sense-client/Dockerfile`): Node.js 22.23.5 build; nginx 1.30.8 for Windows serves `dist\` and forwards `/api`, `/api-docs`, `/mode-chart`, `/health` and the Socket.IO WebSocket to the server. The browser's `Host` is passed on, because the CSRF check compares `Origin` with `Host`.
  - database (`../docker/db/`): PostgreSQL 18.7 Windows binaries + TimescaleDB 2.30.1, the versions of the dump. Started with `pg_ctl`, because `postgres.exe` refuses an administrator account. Data in the `pgdata` volume.
  - RabbitMQ (`../docker/rabbitmq/`, optional `queue` profile): Erlang OTP 28.5.0.9 + RabbitMQ 4.4.1, with a user from `.env` (the `guest` user only logs in locally).
- `../docker-compose.yml` and `../.env.example` live in the workspace folder beside both projects. The server reads its settings from the same `.env`, with `DB_HOST=db`, `UPLOAD_DIR` and `CNC_CERT_DIR` set by compose. Logs, uploads and certificates are bind-mounted from `data\`.
- No server code changed. The steps are in `../docs/docker-setup-guide.md`.

## Alternatives considered

- **Linux containers (official `golang`, `node`, `nginx`, `timescale/timescaledb`, `rabbitmq` images).** These images are smaller, better known, and need no custom database or RabbitMQ image. But the server can't load the 32-bit DLL there, so CNC collection would need the server outside Docker. It was rejected because CNC collection is the product.
- **Database, client and queue in Linux containers, server native on Windows.** It works, but it is two run modes, and the server's versions are again set by hand on each PC.
- **Native install only (`docs/setup-guide.txt`).** Kept for development. It doesn't solve version drift.

## Consequences

- Windows 10/11 Home can't run it. Images are large (Server Core about 5 GB on disk), and the first build takes 20 to 40 minutes.
- No official Windows images exist for PostgreSQL, nginx and RabbitMQ, so their Dockerfiles download from the vendors' sites. A version removed from a vendor's site makes the build fail until its `ARG` line is updated. The VC++ runtimes use Microsoft's "latest" links, the only permanent ones.
- Each Windows container is a small Hyper-V VM with 1 GB of memory by default, so `docker-compose.yml` sets `mem_limit`.
- Docker Desktop starts only after a Windows login, so a factory PC needs auto-login for the app to come back after a power cut.
- A `docker stop` of the database doesn't run a clean PostgreSQL shutdown. PostgreSQL recovers from its WAL at the next start.
