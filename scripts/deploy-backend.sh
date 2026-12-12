#!/usr/bin/env bash
# Deploys the backend to Railway production.  Needs `railway login` and `railway link`.
# Database migrations are not run here: `cd backend && bun run db:migrate`.
set -euo pipefail

API_URL="${API_URL:-https://backend-production-55e64.up.railway.app}"
cd "$(dirname "$0")/.."

[ -z "$(git status --porcelain -- backend bun.lock package.json)" ] ||
  { echo "Commit the backend changes before deploying." >&2; exit 1; }
git fetch -q origin develop
# Railway also deploys develop on every push, so anything else would be undone.
git merge-base --is-ancestor HEAD origin/develop || [ "${FORCE:-}" = 1 ] ||
  { echo "HEAD is not on origin/develop. Merge first, or run with FORCE=1." >&2; exit 1; }

railway up --ci --service backend
# The CDN only purges HTML on deploy; images need this.
railway cdn purge all --service backend

for _ in $(seq 1 30); do
  if health="$(curl -fsS --max-time 10 "$API_URL/health")"; then
    echo "$health"
    exit 0
  fi
  sleep 5
done
echo "Backend did not become healthy." >&2
exit 1
