# OpenClaw Platform Architecture

## System Components

### Platform Server (apps/server/)
Express backend managing instances, auth, config, and gateway communication.
- **Request flow**: Routes → Services → Runtime/DB
- **Auth**: JWT in httpOnly cookie, WorkOS OAuth for production, builtin for dev
- **Database**: PostgreSQL via Knex query builder
- **Runtime**: `RuntimeEngine` interface → Docker or K8s via `RuntimeEngineFactory`
- **WebSocket**: Broadcasts instance events to connected browsers

### Frontend (apps/web/)
React 19 + Vite SPA with Oxide design system.
- CSS variables from `index.css` — no Tailwind, no component library
- `var(--color-primary)` etc. — never hardcode colors
- API calls via centralized `api.ts` wrapper
- i18n: `react-i18next` with 6 locales (`en`, `zh`, `fr`, `de`, `es`, `it`)

### OpenClaw Gateway
Node.js app (npm package `openclaw`) running in Docker containers.
- One `main` agent per container
- Listens on port 18789 (WebSocket RPC + Control UI)
- Config: `openclaw.json` + `auth-profiles.json` + workspace files
- Base image: `node:22-bookworm-slim`

## Provider/Model Architecture

### Platform AI Mode (LiteLLM)
```
Browser → Platform Server → RPC → Gateway → LiteLLM Proxy → AI Provider
                                     ↑
                        models.providers.litellm config
                        apiKey = per-instance virtual key
```

- LiteLLM proxy runs as `openclaw-litellm` in the K8s namespace
- Per-instance virtual keys with budget limits via `LiteLLMKeyManager`
- Wildcard routing (`openrouter/*`) supports any model
- Auto mode tiers: Budget (gpt-4o-mini), Standard (claude-sonnet-4), Premium (claude-opus-4)

### BYOK Mode
```
Browser → Platform Server → RPC → Gateway → Direct Provider (OpenAI, Anthropic, etc.)
                                     ↑
                        Per-provider auth profiles
                        apiKey from user credentials
```

### Model Override Hierarchy
```
chat.send for session X
  → Check session.model override (sessions.patch)?
    YES → Use session model
    NO  → Use agents.defaults.model.primary (instance default)
```

Session override format issue: UI sends bare name (`claude-sonnet-4`) but gateway expects full path (`litellm/anthropic/claude-sonnet-4`).

## Instance Startup Flow

1. Fetch & decrypt user credentials from DB
2. Generate LiteLLM virtual key (platform mode)
3. Call `adapter.seedConfig()` → generates `openclaw.json`, `auth-profiles.json`, workspace files
4. Build container env vars via `adapter.resolveEnv()`
5. Launch container (Docker/K8s)
6. Health check on port 18789
7. Establish persistent WebSocket relay for event streaming

## Config Change Flow (patchGatewayConfig)

1. Deep-merge config patch into DB (always succeeds)
2. If instance running: `reseedConfigFiles()` → re-generate config on disk
3. Read full `openclaw.json` from disk
4. Send `config.patch` RPC with `raw` config + `baseHash` (CAS)
5. Gateway applies config and restarts agent (2s delay)
6. Non-critical if gateway push fails — DB is source of truth

### reseedConfigFiles Behavior
- Preserves `models.providers.litellm` block (baseUrl, apiKey, model list) from on-disk config
- Does NOT preserve `agents.defaults.model` — always uses DB config
- Falls back to removing `openclaw.json` from write set if existing config can't be read

## Gateway Communication

### WebSocket RPC Protocol
```
Client → { type: 'req', id, method, params }
Gateway → { type: 'res', id, result } or { type: 'err', id, error }
Gateway → { type: 'evt', event, data }  (unsolicited events)
```

### Allowed RPC Methods (rpc-proxy.ts)
`chat.send`, `chat.abort`, `chat.history`, `sessions.list`, `sessions.patch`,
`sessions.usage`, `sessions.delete`, `agents.list`, `agents.files.read`,
`agents.files.write`, `health`, `exec.approval.resolve`, `logs.tail`

### Gateway Relay (Persistent)
- Long-lived WebSocket from platform to each running gateway
- Relays streaming events (chat deltas, agent lifecycle) to browser WebSocket
- Reconnects on disconnect, but takes 10-30s after instance restart

## Production Auth Bypass

Production uses WorkOS OAuth — no email/password login. Bypass:

```bash
# Generate JWT via kubectl
kubectl exec -n openclaw-platform deployment/openclaw-platform -- node -e "
  const db = require('knex')({client:'pg', connection:{
    host:process.env.DB_HOST, port:process.env.DB_PORT,
    database:process.env.DB_NAME, user:process.env.DB_USER,
    password:process.env.DB_PASSWORD
  }});
  db('users').where('email','user@example.com').first().then(u => {
    console.log(require('jsonwebtoken').sign(
      {userId:u.id, email:u.email}, process.env.JWT_SECRET, {expiresIn:'24h'}
    ));
    process.exit(0);
  });
"
```

Inject cookie in browser: `document.cookie = "token=<JWT>; path=/; secure; samesite=lax";`

## K8s Deployment

- Namespace: `openclaw-platform`
- Platform: `deployment/openclaw-platform` (1 replica)
- LiteLLM: `deployment/litellm-proxy`
- Gateway instances: StatefulSet per instance (`openclaw-{shortId}`)
- Ingress: GCE HTTP(S) LB with managed cert for `platform.aquaclaw.ai`
- Static IP: `openclaw-platform-ip`
- Secrets: `openclaw-platform-env`, `openclaw-db-credentials`, `litellm-secrets`
