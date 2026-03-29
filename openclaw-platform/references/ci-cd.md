# CI/CD Pipeline

## CI (.github/workflows/ci.yml)

Triggered on push to `master`. Four jobs:

1. **Typecheck**: `tsc --noEmit` on server
2. **Lint**: ESLint on web (0 errors required, warnings OK)
3. **E2E Tests**: Playwright against local server + postgres service container
4. **Bump Version Tag**: Auto-increments semver patch (needs all 3 above to pass), then triggers CD

### E2E Test Configuration
- Config: `playwright.config.ts` — Chromium only, `fullyParallel: true`
- CI skips Docker-dependent tests via `testIgnore`: `credential-secretref`, `instance-lifecycle`, `github-copilot-flow`, `litellm-lifecycle`, `milestone-validation`, `snapshot-browser`, `oauth-smoke`
- Production tests (`production.spec.ts`, `chat-streaming.spec.ts`, `chat-complete.spec.ts`) self-skip without `PROD_*` env vars
- Retries: 2 on CI, 0 locally

### Pre-push Hook
`.githooks/pre-push` runs: build shared → typecheck server + lint web in parallel. Blocked on failure.

```bash
npm run build -w @openclaw-platform/shared && \
npm run typecheck -w @openclaw-platform/server & \
npm run lint -w @openclaw-platform/web & wait
```

## CD (.github/workflows/cd.yml)

Triggered by tag push (`v*`) or `workflow_dispatch` with `tag` input.

Two jobs:
1. **Build & Push Image**: Docker buildx → GCP Artifact Registry (`europe-west1-docker.pkg.dev/jinko-agent/agent-docker-repo/openclaw-platform`)
2. **Deploy to GKE**: `kubectl set image` + `rollout status` on `agent-gke-cluster` (europe-west1)

### GCP Authentication
- Workload Identity Federation (WIF) pool: `github-actions`
- Service account: `github-actions-cd@jinko-agent.iam.gserviceaccount.com`
- Permissions: `artifactregistry.writer`, `container.developer`
- Secrets: `GCP_WORKLOAD_IDENTITY_PROVIDER`, `GCP_SERVICE_ACCOUNT`

### Manual CD Trigger
```bash
gh workflow run CD --field tag=v1.3.6
```

### K8s Manifest Changes
CD only updates the image tag. For env var changes (e.g. `CORS_ORIGIN`), apply the manifest separately:
```bash
kubectl apply -f k8s/platform/deployment.yaml -n openclaw-platform
```
Ensure the image tag in the YAML matches the latest deployed version to avoid rollback.
