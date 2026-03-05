#!/usr/bin/env bash
# Simulate developer workflow: change code, commit, push, watch pipeline, confirm deployment.
# Prereqs: test-app repo cloned, Jenkins job created from this repo, kubectl + access to cluster.
# Usage: ./scripts/developer-workflow.sh [optional-git-remote]

set -e
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$REPO_ROOT"

REMOTE="${1:-origin}"
BRANCH="${BRANCH:-main}"
APP_NAMESPACE="${APP_NAMESPACE:-default}"
RELEASE_NAME="${RELEASE_NAME:-test-app}"

echo "=== 1. Make a small code change ==="
echo "DevSecOps PaaS test app running (build $(date +%s))" > "$REPO_ROOT/.build-id"
# Optionally change app.js message
# sed -i.bak "s/DevSecOps PaaS test app running/DevSecOps PaaS test app running (build $(date +%s))/" app.js

echo "=== 2. Commit and push ==="
git add -A
git status
git diff --staged --quiet && { echo "No changes to commit."; exit 1; }
git commit -m "chore: trigger pipeline build $(date +%s)"
git push "$REMOTE" "$BRANCH"

echo "=== 3. Pipeline should run in Jenkins. Wait for build to complete (e.g. 2–5 min). ==="
echo "    Jenkins: check your job for this repo. Build number will be the new image tag."
echo "    Then ArgoCD will sync and deploy the new image."
echo ""
echo "=== 4. Verify deployment (run after pipeline + ArgoCD sync) ==="
echo "    kubectl get pods -n $APP_NAMESPACE -l app.kubernetes.io/name=$RELEASE_NAME"
echo "    kubectl get svc -n $APP_NAMESPACE -l app.kubernetes.io/name=$RELEASE_NAME"
echo "    kubectl logs -n $APP_NAMESPACE -l app.kubernetes.io/name=$RELEASE_NAME --tail=20"
echo ""
echo "=== 5. Test HTTP endpoint (if Service/Ingress exposed) ==="
echo "    kubectl port-forward -n $APP_NAMESPACE svc/<service-name> 8080:80"
echo "    curl http://localhost:8080/"
echo "    Expected: DevSecOps PaaS test app running"
echo ""
echo "Done. Run the kubectl commands above after the pipeline finishes."
