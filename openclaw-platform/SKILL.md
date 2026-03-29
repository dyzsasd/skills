---
name: openclaw-platform
description: "Development guide for the OpenClaw Platform — a multi-tenant management platform for AI agent instances. Use when working in the aquarium repository, contributing features or fixes to the platform, understanding the OpenClaw gateway architecture, debugging instance lifecycle issues, working with provider/model configuration, or navigating the monorepo structure. Triggers on: openclaw, aquarium, gateway instance, agent type, provider model, litellm, billing mode, platform AI, BYOK, instance lifecycle, gateway relay, config patch, sessions patch, openclaw platform development, contribute to openclaw."
---

# OpenClaw Platform Development Guide

## Architecture Overview

Multi-tenant platform managing OpenClaw Gateway instances. Each instance runs one AI agent (`main`) in a Docker/K8s container.

```
apps/server/     → Express backend (port 3001)
apps/web/        → React + Vite frontend (port 5173)
packages/shared/ → Shared TypeScript types
k8s/platform/    → Kubernetes manifests
openclaw/        → Gateway Docker image build
```

## Key Concepts

### Instance Lifecycle
`created` → `starting` → `running` → `stopping` → `stopped`; any → `error`

Only `InstanceManager` transitions state. Never update `instances.status` directly.

### Provider/Model System

Two billing modes:
- **Platform AI** (`billingMode: 'platform'`): Routes through LiteLLM proxy. Model format: `litellm/{provider}/{model}`.
- **BYOK** (`billingMode: 'byok'`): Direct provider keys. Multiple auth profiles per provider.

Two model scopes:
- **Instance-level** (`PATCH /config`): Sets `agents.defaults.model.primary`. Requires restart.
- **Session-level** (`sessions.patch` RPC): Per-chat override in `sessions.json`. Immediate.

### Gateway Communication
Platform connects via WebSocket RPC on port 18789 — ephemeral calls for RPC, persistent relay for streaming events.

See [references/architecture.md](references/architecture.md) for full details.

## Development Workflow

```bash
npm install
npm run build -w @openclaw-platform/shared     # Build shared FIRST
npm run dev -w @openclaw-platform/server        # Backend (port 3001)
npm run dev -w @openclaw-platform/web           # Frontend (port 5173)
docker compose -f docker-compose.dev.yml up -d  # PostgreSQL + LiteLLM
```

Server `.ts` imports MUST use `.js` extension (NodeNext ESM). Web app does NOT (Vite resolves bare specifiers).

## CI/CD

Push to master: Typecheck → Lint → E2E Tests → Bump Tag → CD (Build + Deploy to GKE).

Docker-dependent tests excluded in CI via `playwright.config.ts` `testIgnore`.

See [references/ci-cd.md](references/ci-cd.md) for details.

## Key Files

| File | Purpose |
|------|---------|
| `apps/server/src/services/instance-manager.ts` | Instance lifecycle, config patching |
| `apps/server/src/agent-types/openclaw/adapter.ts` | Gateway config generation, RPC proxy |
| `apps/server/src/config.ts` | Centralized env config |
| `apps/server/src/routes/rpc-proxy.ts` | RPC method allowlist |
| `apps/server/src/routes/litellm-models.ts` | Model list API |
| `apps/web/src/components/AITab.tsx` | Provider/model selection UI |
| `apps/web/src/components/chat/ChatTab.tsx` | Chat UI, session model override |
| `apps/web/src/index.css` | Design system CSS tokens |

## Common Tasks

### Add an RPC method
Add to `ALLOWED_RPC_METHODS` in `apps/server/src/routes/rpc-proxy.ts`.

### Add i18n strings
Update ALL 6 locale files in `apps/web/src/i18n/locales/`.

### Database migrations
```bash
npm run migrate:make -w @openclaw-platform/server -- migration_name
```

### Production auth bypass (WorkOS)
Generate JWT via kubectl, inject as cookie. See [references/architecture.md](references/architecture.md).

## Pitfalls

- Build `packages/shared` before server typecheck or web build.
- Gateway `allowedOrigins` uses `config.corsOrigin` — must match actual domain.
- `reseedConfigFiles` preserves `models.providers.litellm` but NOT agent model selection.
- Gateway `config.patch` triggers internal restart (clears sessions).
- Stub agent types (`opencode`, `claude-code`) have no adapters — null-check.
