#!/usr/bin/env bash
set -euo pipefail

# Auto-source .env.local if PROJECT_ID isn't set
if [ -z "${GCP_PROJECT_ID:-}" ] && [ -f .env.local ]; then
  echo ">>> Sourcing .env.local..."
  set +euo pipefail
  source .env.local
  set -euo pipefail
fi

# ─── Configuration ───────────────────────────────────────────────────────────
PROJECT_ID="${GCP_PROJECT_ID:?Set GCP_PROJECT_ID (source .env.local first)}"
REGION="${GCP_REGION:-asia-south2}"
SERVICES=("searxng" "users" "god-svc" "find-my-trip" "video-gen-svc" "resume" "api-gateway")

echo "=== p22194 Cloud Run Deployment ==="
echo "Project: $PROJECT_ID"
echo "Region:  $REGION"
echo ""

# ─── Step 1: Enable APIs ────────────────────────────────────────────────────
echo ">>> Enabling required GCP APIs..."
gcloud services enable \
  run.googleapis.com \
  containerregistry.googleapis.com \
  secretmanager.googleapis.com \
  cloudbuild.googleapis.com \
  --project="$PROJECT_ID"

# ─── Step 2: Create Secret Manager secrets ──────────────────────────────────
echo ">>> Creating Secret Manager secrets (skipping if they exist)..."

create_secret() {
  local name="$1"
  local value="$2"
  if gcloud secrets describe "$name" --project="$PROJECT_ID" &>/dev/null; then
    echo "    Secret '$name' already exists, adding new version..."
    echo -n "$value" | gcloud secrets versions add "$name" --project="$PROJECT_ID" --data-file=-
  else
    echo "    Creating secret '$name'..."
    echo -n "$value" | gcloud secrets create "$name" --project="$PROJECT_ID" --data-file=- --replication-policy="automatic"
  fi
}

JWT_SECRET="${JWT_SECRET:-$(openssl rand -hex 32)}"
SEARXNG_SECRET="${SEARXNG_SECRET:-$(openssl rand -hex 24)}"

create_secret "jwt-secret" "$JWT_SECRET"
create_secret "searxng-secret" "$SEARXNG_SECRET"
create_secret "mongo-uri" "${MONGO_URI:?Set MONGO_URI (MongoDB Atlas connection string)}"
create_secret "agent-url" "${AGENT_URL:-}"
create_secret "agent-api-key" "${AGENT_API_KEY:-}"

# ─── Step 3: Build all container images ─────────────────────────────────────
echo ">>> Building container images with Cloud Build..."
gcloud builds submit --config cloudbuild.yaml --project="$PROJECT_ID" .

# ─── Step 4: Deploy services (in dependency order) ──────────────────────────
deploy_service() {
  local name="$1"
  local yaml="cloudrun/${name}.yaml"

  echo ">>> Deploying $name..."

  # Replace PROJECT_ID in the yaml
  local tmpyaml="/tmp/cloudrun-${name}.yaml"
  sed "s/PROJECT_ID/$PROJECT_ID/g" "$yaml" > "$tmpyaml"

  gcloud run services replace "$tmpyaml" \
    --region="$REGION" \
    --project="$PROJECT_ID"

  rm -f "$tmpyaml"
}

for svc in "${SERVICES[@]}"; do
  deploy_service "$svc"
done

# ─── Step 4b: IAM bindings for service-to-service communication ───────────
echo ">>> Granting run.invoker for inter-service communication..."
for svc in "${SERVICES[@]}"; do
  gcloud run services add-iam-policy-binding "$svc" \
    --region="$REGION" \
    --project="$PROJECT_ID" \
    --member="allUsers" \
    --role="roles/run.invoker" 2>/dev/null || true
done

# ─── Step 4c: Inject search fallback keys into find-my-trip ────────────────
echo ">>> Injecting search fallback API keys into find-my-trip..."
FMT_ENV_VARS="AGENT_MODEL=llama3.2"
if [ -n "${TAVILY_API_KEY:-}" ]; then
  FMT_ENV_VARS="$FMT_ENV_VARS,TAVILY_API_KEY=$TAVILY_API_KEY"
fi
if [ -n "${BRAVE_API_KEY:-}" ]; then
  FMT_ENV_VARS="$FMT_ENV_VARS,BRAVE_API_KEY=$BRAVE_API_KEY"
fi
gcloud run services update find-my-trip \
  --region="$REGION" \
  --project="$PROJECT_ID" \
  --update-env-vars="$FMT_ENV_VARS"

# ─── Step 5: Print service URLs ─────────────────────────────────────────────
echo ">>> Fetching service URLs..."

get_url() {
  gcloud run services describe "$1" --region="$REGION" --project="$PROJECT_ID" --format='value(status.url)'
}

SEARXNG_URL=$(get_url "searxng")
USERS_URL=$(get_url "users")
GODSVC_URL=$(get_url "god-svc")
FMT_URL=$(get_url "find-my-trip")
VIDEO_GEN_URL=$(get_url "video-gen-svc")
RESUME_URL=$(get_url "resume")
GW_URL=$(get_url "api-gateway")

echo ""
echo "=== Service URLs ==="
echo "searxng:      $SEARXNG_URL"
echo "users:        $USERS_URL"
echo "god-svc:      $GODSVC_URL"
echo "find-my-trip: $FMT_URL"
echo "video-gen:    $VIDEO_GEN_URL"
echo "resume:       $RESUME_URL"
echo "api-gateway:  $GW_URL"
echo ""

echo "=== Deployment Complete ==="
echo ""
echo "Public URL: https://api.prrrathm.com"
echo "Temporary:  $GW_URL"
echo ""
echo "Next: test with curl https://api.prrrathm.com/health/live"
