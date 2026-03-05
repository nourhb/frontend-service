# Simulate developer workflow on Windows: change code, commit, push, then verify.
# Prereqs: test-app repo cloned, Jenkins job for this repo, kubectl + cluster access.
# Usage: .\scripts\developer-workflow.ps1 [-Remote "origin"] [-Branch "main"]

param(
    [string]$Remote = "origin",
    [string]$Branch = "main",
    [string]$AppNamespace = "default",
    [string]$ReleaseName = "test-app"
)

$ErrorActionPreference = "Stop"
$RepoRoot = Split-Path $PSScriptRoot -Parent
Set-Location $RepoRoot

Write-Host "=== 1. Make a small code change ==="
$buildId = [int][double]::Parse((Get-Date -UFormat %s))
Set-Content -Path "$RepoRoot\.build-id" -Value "DevSecOps PaaS test app running (build $buildId)"

Write-Host "=== 2. Commit and push ==="
git add -A
git status
$staged = git diff --staged --name-only
if (-not $staged) { Write-Error "No changes to commit." }
git commit -m "chore: trigger pipeline build $buildId"
git push $Remote $Branch

Write-Host "=== 3. Pipeline runs in Jenkins. Wait for build + ArgoCD sync (e.g. 2-5 min). ==="
Write-Host "    Then run the verification commands below."
Write-Host ""
Write-Host "=== 4. Verify deployment (run after pipeline completes) ==="
Write-Host "    kubectl get pods -n $AppNamespace -l app.kubernetes.io/name=$ReleaseName"
Write-Host "    kubectl get svc -n $AppNamespace -l app.kubernetes.io/name=$ReleaseName"
Write-Host "    kubectl logs -n $AppNamespace -l app.kubernetes.io/name=$ReleaseName --tail=20"
Write-Host ""
Write-Host "=== 5. Test HTTP endpoint ==="
Write-Host "    kubectl port-forward -n $AppNamespace svc/default-test-app 8080:80"
Write-Host "    curl http://localhost:8080/"
Write-Host "    Expected: DevSecOps PaaS test app running"
