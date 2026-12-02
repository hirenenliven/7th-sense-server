# escape=`
# 7th Sense server image (Windows container, Docker Desktop in "Windows containers" mode).
# The server is built 32-bit (GOARCH=386) because the CNC DLL in Lib\ is 32-bit Windows code.
# Build and run with docker compose from the workspace: see ../docs/docker-setup-guide.md

# ---- Stage 1: build server.exe and seed-superadmin.exe (32-bit) ----
FROM golang:1.27.4-windowsservercore-ltsc2022 AS build
SHELL ["powershell", "-NoProfile", "-Command", "$ErrorActionPreference = 'Stop'; $ProgressPreference = 'SilentlyContinue';"]
WORKDIR C:\src
ENV GOARCH=386 CGO_ENABLED=0
COPY go.mod go.sum ./
RUN go mod download; if ($LASTEXITCODE) { exit $LASTEXITCODE }
COPY . .
RUN go build -trimpath -o C:\out\server.exe ./cmd/server; if ($LASTEXITCODE) { exit $LASTEXITCODE }; `
    go build -trimpath -o C:\out\seed-superadmin.exe ./cmd/seed-superadmin; if ($LASTEXITCODE) { exit $LASTEXITCODE }

# ---- Stage 2: runtime (Server Core runs 32-bit programs; Nano Server cannot) ----
FROM mcr.microsoft.com/windows/servercore:10.0.20348.5873
SHELL ["powershell", "-NoProfile", "-Command", "$ErrorActionPreference = 'Stop'; $ProgressPreference = 'SilentlyContinue';"]
# Visual C++ runtime (x86) needed by the CNC DLLs
RUN Invoke-WebRequest https://aka.ms/vs/17/release/vc_redist.x86.exe -OutFile C:\vc_redist.x86.exe; `
    Start-Process C:\vc_redist.x86.exe -ArgumentList '/install', '/quiet', '/norestart' -Wait; `
    Remove-Item C:\vc_redist.x86.exe
WORKDIR C:\app
COPY --from=build C:\out\ C:\app\
COPY Lib\ C:\app\Lib\
# logs\, uploads\ and certs\ are mounted from the workspace data\ folder (docker-compose.yml)
EXPOSE 8080
CMD ["C:\\app\\server.exe"]
