# MedPanel — API-First, Cloud-Native Server Management Control Panel

MedPanel is a modern control panel designed to manage VPS nodes, websites, databases, and Docker applications. Built with a Next.js frontend dashboard, a Laravel backend API, and a lightweight Go-based server agent, it offers a secure and high-performance alternative to traditional cPanel and Plesk panels.

---

## 🚀 Directory Layout

```
.
├── dashboard/               # Next.js Frontend Dashboard (TypeScript, TailwindCSS)
├── panel/                   # Laravel API Backend (PHP 8.2+, MariaDB, Redis)
│   ├── app/                 # Backend Controller, Models, Services & Queued Jobs
│   ├── config/              # Application Config
│   ├── database/            # Migrations & Seeds
│   │   └── schema.sql       # MariaDB Database Schema DDL Blueprint
│   └── routes/              # api.php Endpoint Routers
├── agent/                   # Go Server Daemon (med-agent)
│   ├── cmd/                 # Entrypoint main.go
│   ├── pkg/                 # Package modules (nginx, docker, metrics, ssh)
│   ├── proto/               # gRPC Protobuf definition file (agent.proto)
│   └── go.mod
├── installer/               # Installation script (install.sh)
└── docker-compose.yml       # Local dev env (MariaDB + Redis)
```

---

## 🛠️ Getting Started (Local Development)

### 1. Launch Services (Database & Cache)
To boot the local development MariaDB database and Redis cache, execute:
```bash
docker compose up -d
```
- **MariaDB Access**: `localhost:3306` (User: `medpanel_user`, Password: `medpanel_password`, DB: `medpanel`)
- **Redis Cache Access**: `localhost:6379`

### 2. Database Schema DDL
The database DDL is written in [schema.sql](file:///c:/Users/Mohamed/Desktop/Active/NovaPanel/panel/database/schema.sql). You can run this against the Docker container to initialize the tables:
```bash
docker exec -i medpanel_db mariadb -u medpanel_user -pmedpanel_password medpanel < panel/database/schema.sql
```

### 3. Compiling gRPC Protocol Buffers
To rebuild the Go structs and gRPC service client/server stubs for the Go agent, use `protoc`:
```bash
cd agent
protoc --go_out=. --go-grpc_out=. proto/agent.proto
```
The protobuf contracts are detailed inside [agent.proto](file:///c:/Users/Mohamed/Desktop/Active/NovaPanel/agent/proto/agent.proto).

---

## 🔌 API Reference (MVP First Release)

The backend panel routes requests via `/api/v1/`. The central panel interacts with the frontend dashboard and targets the `med-agent` binary running on individual nodes.

### Authentication & Profiles
- `POST /api/v1/auth/login` — Authentication handler returning JSON Web Tokens (JWT) + session cookie.
- `POST /api/v1/auth/logout` — Blacklists authentication token.
- `GET /api/v1/auth/me` — Authenticated profile fetch.
- `POST /api/v1/auth/2fa/setup` — Setup MFA credentials.
- `POST /api/v1/auth/2fa/verify` — Validates the MFA challenge.

### Server Node Infrastructure
- `GET /api/v1/servers` — Returns metadata for all bound VPS servers.
- `POST /api/v1/servers` — Registers a new server target.
- `GET /api/v1/servers/{id}` — Fetches technical specification (CPU cores, RAM size, disk space).
- `DELETE /api/v1/servers/{id}` — De-registers server.
- `POST /api/v1/servers/{id}/power` — Triggers reboot or shutdown operations.
- `GET /api/v1/servers/{id}/monitoring` — Resource usage graph history datasets.
- `GET /api/v1/servers/{id}/terminal` — Upgrades request context to a WebSocket for secure PTY shell interaction.

### Website Management
- `GET /api/v1/websites` — Lists active hosted websites.
- `POST /api/v1/websites` — Deploys directory paths, creates PHP-FPM socket configuration pools, reloads Nginx.
- `DELETE /api/v1/websites/{id}` — Deletes web directory paths and site configuration files.
- `POST /api/v1/websites/{id}/logs` — Streams current website error and access log messages.

### Database Management
- `GET /api/v1/databases` — Lists active databases.
- `POST /api/v1/databases` — Provisions database user, encrypts password, creates table bounds.
- `DELETE /api/v1/databases/{id}` — Drops database.

### File Manager
- `GET /api/v1/servers/{id}/files?path={path}` — Directory browser list.
- `POST /api/v1/servers/{id}/files/upload` — File upload route.
- `GET /api/v1/servers/{id}/files/download?path={path}` — File download stream.
- `POST /api/v1/servers/{id}/files/archive` — Compression actions (ZIP/unzip files).
- `POST /api/v1/servers/{id}/files/write` — Code/text file content write.

---

## 🔐 Security Principles

1. **No Raw Command execution**: The agent does not support general shell execution. Commands like database generation, site creation, and config parsing are structured actions inside the agent code. Input parameters are verified against strict patterns before execution.
2. **PHP-FPM Privilege Separation**: Each site runs under a dedicated, low-privilege system user. The configuration directories enforce strict ownership permissions.
3. **Encrypted Node Handshakes**: The Panel communicates with agent nodes over TLS-encrypted gRPC, authenticated via signing keys or client certificates.
4. **Comprehensive Logging**: Every action creates an immutable log entry in the `audit_logs` table.
