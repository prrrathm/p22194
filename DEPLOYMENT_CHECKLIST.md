# Deployment Checklist for p22194

This document serves as a reference for any coding agent deploying services or clients in the p22194 project. Follow this checklist to avoid common deployment mistakes.

---

## Project Structure

This is a monorepo using Git submodules. Each service and client has its own dedicated repository.

```
p22194/                          # Main monorepo (https://github.com/prrrathm/p22194.git)
├── services/                   # Backend services (deployed to GCP Cloud Run)
│   ├── api-gateway/            # → https://github.com/prrrathm/p22194-api-gateway.git
│   ├── users/                  # → https://github.com/prrrathm/p22194-svc-users.git
│   ├── god-svc/                # → https://github.com/prrrathm/p22194-god-svc.git
│   ├── find-my-trip/           # → https://github.com/prrrathm/find-my-trip-svc.git
│   ├── searxng/
│   └── video-gen-svc/          # → https://github.com/prrrathm/video-gen-svc.git
├── clients/                    # Frontend clients (deployed to Vercel)
│   ├── p22194-god-client/      # → https://github.com/prrrathm/p22194-god-client.git
│   ├── find-my-trip-client/    # → https://github.com/prrrathm/find-my-trip-client.git
│   ├── video-gen-client/       # → https://github.com/prrrathm/video-gen-client.git
│   └── pratham-portfolio/      # → https://github.com/prrrathm/pratham-portfolio.git
├── deploy.sh                   # GCP Cloud Run deployment script
├── cloudbuild.yaml             # Cloud Build configuration
├── Dockerfile.*                # Dockerfiles for each service
└── cloudrun/*.yaml             # Cloud Run service YAMLs
```

### Git Submodule Structure

**Important**: Each client is a Git submodule with its own remote repository. Vercel projects are connected to their respective submodule repos (NOT the main monorepo).

| Client | Git Repository | Vercel Project |
|--------|---------------|----------------|
| `p22194-god-client` | `prrrathm/p22194-god-client` | `p22194-god-client` |
| `find-my-trip-client` | `prrrathm/find-my-trip-client` | `find-my-trip-client` |
| `video-gen-client` | `prrrathm/video-gen-client` | `video-gen-client` |
| `pratham-portfolio` | `prrrathm/pratham-portfolio` | `pratham-portfolio` |

---

## Quick Reference

| Service/Client | URL | Platform |
|---------------|-----|----------|
| `api-gateway` | https://api.prrrathm.com | GCP Cloud Run |
| `users` | https://users-3b3mud4qva-em.a.run.app | GCP Cloud Run |
| `god-svc` | https://god-svc-3b3mud4qva-em.a.run.app | GCP Cloud Run |
| `find-my-trip` | https://find-my-trip-3b3mud4qva-em.a.run.app | GCP Cloud Run |
| `video-gen-svc` | https://video-gen-svc-3b3mud4qva-em.a.run.app | GCP Cloud Run |
| `searxng` | https://searxng-3b3mud4qva-em.a.run.app | GCP Cloud Run |
| `p22194-god-client` | https://god.prrrathm.com | Vercel |
| `find-my-trip-client` | https://findmytrip.prrrathm.com | Vercel |
| `video-gen-client` | https://videogen.prrrathm.com | Vercel |
| `pratham-portfolio` | https://prrrathm.com | Vercel |

---

## Pre-Deployment Checklist

### For Backend Services (GCP Cloud Run)

#### 1. Dockerfile Verification
- [ ] Multi-stage build (build stage + runtime stage)
- [ ] Correct base images (node:22-alpine for build, gcr.io/distroless/nodejs22-debian12 for runtime)
- [ ] Correct exposed port (matches Cloud Run YAML)
- [ ] Correct entry point (`node app/index.js` for services, `node server/index.js` for searxng/video-gen-svc)
- [ ] No secrets hardcoded in Dockerfile
- [ ] `.dockerignore` excludes node_modules, dist, .env files

#### 2. Cloud Run YAML Verification
- [ ] Correct image reference (`gcr.io/p22194/SERVICE_NAME`)
- [ ] Correct port number (must match Dockerfile EXPOSE)
- [ ] `allowUnauthenticated: true` for public services
- [ ] Environment variables include all required secrets
- [ ] Memory and CPU limits are appropriate
- [ ] Min/max instances are set correctly

#### 3. Environment Variables
- [ ] All required environment variables are listed in Cloud Run YAML
- [ ] Secrets are properly referenced (use GCP Secret Manager)
- [ ] No hardcoded API keys or passwords
- [ ] Database connection strings are correct

#### 4. Build Verification
- [ ] Run `docker build` locally to verify Dockerfile
- [ ] Run `docker run` locally to verify the container starts
- [ ] Check logs for any errors

### For Frontend Clients (Vercel)

#### 1. Framework Detection
- [ ] `vercel.json` specifies correct framework (`nextjs`, `null` for React Router)
- [ ] `outputDirectory` is correct (`.next` for Next.js, `build/client` for React Router)
- [ ] `buildCommand` is correct (`bun run build` or `next build`)
- [ ] `installCommand` is correct (`bun install`)

#### 2. API URL Configuration
- [ ] Environment variable `VITE_API_BASE_URL` or `NEXT_PUBLIC_API_BASE_URL` is set
- [ ] Environment variable points to production API URL (not localhost)
- [ ] No hardcoded `localhost` URLs in source code
- [ ] Environment variable is set in Vercel dashboard (Production, Preview, Development)

**Required environment variables:**
| Client | Environment Variable | Value |
|--------|---------------------|-------|
| `p22194-god-client` | `VITE_API_BASE_URL` | `https://api.prrrathm.com` |
| `find-my-trip-client` | `VITE_API_BASE_URL` | `https://api.prrrathm.com` |
| `video-gen-client` | `VITE_API_BASE_URL` | `https://api.prrrathm.com` |
| `pratham-portfolio` | `NEXT_PUBLIC_API_BASE_URL` | `https://api.prrrathm.com` |

**Setting env vars via CLI:**
```bash
# Remove empty/wrong value
vercel env rm VITE_API_BASE_URL production

# Add correct value
echo "https://api.prrrathm.com" | vercel env add VITE_API_BASE_URL production
```

#### 3. Routing Configuration
- [ ] SPA clients have `ssr: false` in `react-router.config.ts`
- [ ] `vercel.json` has correct rewrites for client-side routing
- [ ] Next.js apps have correct `next.config.js`

#### 4. Build Verification
- [ ] Run `bun run build` locally to verify build succeeds
- [ ] Check for TypeScript errors
- [ ] Verify no environment variables are missing

#### 5. Git Connection
- [ ] Vercel project is connected to the correct **submodule repository** (NOT the main monorepo)
- [ ] Branch rules are configured (production branch: main)
- [ ] Deploy hooks are set up if needed

**Correct git connection per client:**
```bash
# From client directory
vercel git connect https://github.com/prrrathm/SUBMODULE_REPO.git
```

**Example:**
```bash
cd clients/video-gen-client
vercel git connect https://github.com/prrrathm/video-gen-client.git
```

---

## Deployment Pipeline

### Step 1: Audit Changes
1. Check modified files: `git status`
2. Review changes: `git diff`
3. Verify no secrets are exposed
4. Check for hardcoded URLs (especially localhost)

### Step 2: Update Environment Variables
1. **GCP Cloud Run**: Update `cloudrun/*.yaml` files with new env vars
2. **Vercel**: Use `vercel env add` CLI or Vercel dashboard
3. Verify env vars are set for correct environments (Production, Preview, Development)

### Step 3: Build and Test Locally
1. **Services**: `docker build -t SERVICE_NAME .` and `docker run -p 8080:8080 SERVICE_NAME`
2. **Clients**: `bun run build` and verify no errors
3. **TypeScript**: Run `bun run typecheck` if available

### Step 4: Deploy to GCP Cloud Run
```bash
# From project root
./deploy.sh
```
This will:
1. Build all container images via Cloud Build
2. Push images to GCR
3. Deploy all 6 services to Cloud Run
4. Output service URLs

### Step 5: Deploy to Vercel
```bash
# From client directory
vercel --prod --yes
```
Or use the Vercel dashboard for manual deployments.

### Step 6: Verify Git Connection
Ensure each Vercel project is connected to its submodule repo:
```bash
# From client directory
vercel git connect https://github.com/prrrathm/SUBMODULE_REPO.git
```

**Quick reference:**
| Client | Command |
|--------|---------|
| `p22194-god-client` | `vercel git connect https://github.com/prrrathm/p22194-god-client.git` |
| `find-my-trip-client` | `vercel git connect https://github.com/prrrathm/find-my-trip-client.git` |
| `video-gen-client` | `vercel git connect https://github.com/prrrathm/video-gen-client.git` |
| `pratham-portfolio` | `vercel git connect https://github.com/prrrathm/pratham-portfolio.git` |

### Step 6: Verify Deployment
1. Check service health endpoints
2. Test API endpoints
3. Verify frontend loads correctly
4. Check browser console for errors

---

## Common Mistakes and How to Avoid Them

### 1. Hardcoded Localhost URLs
**Problem**: Client code uses `http://localhost:8080` as fallback.
**Solution**: 
- Set `VITE_API_BASE_URL` or `NEXT_PUBLIC_API_BASE_URL` environment variable in Vercel
- Value should be `https://api.prrrathm.com`

### 2. Missing .vercelignore
**Problem**: Vercel builds fail due to symlinks or large directories.
**Solution**: Create `.vercelignore` in client directory:
```
.codegraph
omo
.playwright-mcp
```

### 3. Wrong Framework Detection
**Problem**: Vercel doesn't detect the correct framework.
**Solution**: Set `framework` in `vercel.json`:
- Next.js: `"framework": "nextjs"`
- React Router: `"framework": null`

### 4. Missing Region Configuration
**Problem**: Deployments are slow in India.
**Solution**: Add `"regions": ["bom1"]` to `vercel.json` for all clients.

### 5. Empty Environment Variables
**Problem**: Env vars exist but are set to empty string.
**Solution**: Remove and re-add with correct value:
```bash
vercel env rm ENV_VAR_NAME production
echo "CORRECT_VALUE" | vercel env add ENV_VAR_NAME production
```

### 6. Git Repository Not Connected
**Problem**: Vercel doesn't auto-deploy on push.
**Solution**: Connect to the correct submodule repo (NOT the main monorepo):
```bash
# From client directory
vercel git connect https://github.com/prrrathm/SUBMODULE_REPO.git
```

**Example for video-gen-client:**
```bash
cd clients/video-gen-client
vercel git connect https://github.com/prrrathm/video-gen-client.git
```

**Warning**: Do NOT connect to `https://github.com/prrrathm/p22194.git` — that's the main monorepo!

---

## Post-Deployment Verification

### Services (GCP Cloud Run)
```bash
# Check service status
gcloud run services list --region=asia-south2

# Check service logs
gcloud run services logs read SERVICE_NAME --region=asia-south2 --limit=50

# Test API endpoint
curl https://api.prrrathm.com/health
```

### Clients (Vercel)
```bash
# Check deployment status
vercel ls

# Check environment variables
vercel env ls

# Pull env vars to verify
vercel env pull .env.vercel.prod --environment production
```

---

## Emergency Rollback

### GCP Cloud Run
```bash
# List revision history
gcloud run revisions list --service=SERVICE_NAME --region=asia-south2

# Rollback to previous revision
gcloud run services update-traffic SERVICE_NAME --region=asia-south2 --to-revisions=REVISION_NAME=100
```

### Vercel
```bash
# List deployments
vercel ls

# Promote a previous deployment
vercel promote DEPLOYMENT_URL
```

---

## Notes

- **Kitchen client and service are excluded** from deployment per user instruction
- **GCP project**: `p22194` (org: `prathms-projects-a41e963b`)
- **Vercel team**: `prathms-projects-a41e963b` (account: `prrrathm`)
- **GCP region**: `asia-south2` (Delhi)
- **Vercel region**: `bom1` (Mumbai)
- **Git structure**: Monorepo with submodules — each client has its own repo connected to Vercel

---

*Last updated: 2026-07-15*
