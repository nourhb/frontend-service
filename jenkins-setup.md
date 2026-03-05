# Jenkins Setup & Credentials (PAAS)

This document explains how to configure Jenkins so the `Jenkinsfile` pipeline in `paas/test-app` runs and enforces SonarQube, Trivy and Cosign checks.

1) Required Jenkins plugins
- Pipeline
- Docker Pipeline
- Git Plugin / GitHub Branch Source
- Credentials Binding
- SonarQube Scanner for Jenkins
- HTTP Request Plugin (optional)

2) Tools to install on build agents
- Docker CLI (to build/push images)
- `trivy` CLI available in PATH
- `cosign` CLI available in PATH
- `sonar-scanner` installed or available via SonarQube plugin

3) Credentials to create in Jenkins (IDs used by the Jenkinsfile)
- `harbor-creds` (Username/password) — Harbor push/pull credentials
- `cosign-key-file` (Secret File) — Cosign private key file used to sign images
- `gitops-token` (Secret text or Username/Password) — Token used to push updated Helm values to GitOps repo

Note: the pipeline now relies on a small Node helper at `paas/scripts/update-gitops.js` to perform structured YAML edits
in the GitOps repo. That helper depends on `js-yaml` and `minimist` and must be installed on the build agent workspace
or will be installed automatically by the pipeline via `npm ci` in `paas/scripts`.

4) GitOps SSH deploy key (recommended)
- Create a Jenkins credential of type "SSH Username with private key" with the following details:
	- ID: `gitops-ssh-key`
	- Username: `git`
	- Private Key: *Enter the deploy key (private key) that has push access to the GitOps repo*

When using the SSH deploy key, the pipeline uses `sshagent(['gitops-ssh-key'])` and performs an `ssh-keyscan github.com`
to populate `~/.ssh/known_hosts` on the agent so the first-time SSH host check is non-interactive.

4) SonarQube configuration
- Add SonarQube server in Jenkins (Manage Jenkins → Configure System → SonarQube servers) and name it `sonar` (or change name in Jenkinsfile).
- Configure `sonar-scanner` on agents or rely on the SonarQube plugin.

5) How the pipeline enforces rules
- Trivy stage runs `trivy image --severity CRITICAL` and fails the build if any CRITICAL vulnerabilities are found.
- SonarQube stage runs `sonar-scanner` then `waitForQualityGate()` — pipeline fails if quality gate is not `OK`.
- Cosign stage signs the image before pushing; the cluster should enforce signed images via OPA/Gatekeeper. If Cosign signing fails the pipeline fails.

6) Notes on GitOps and ArgoCD
- The pipeline commits updated Helm values to the GitOps repository. ArgoCD (configured to watch the repo) will detect changes and sync automatically.
- Ensure the `gitops-token` has push access to the GitOps repo and that ArgoCD is allowed to sync the target namespace.

7) Example Jenkins job setup
- Create a multibranch pipeline job that points at the `test-app` repository. Jenkins will discover branches and run the `Jenkinsfile` in each branch.

8) Security and best practices
- Use scoped tokens for `gitops-token` and rotate regularly.
- Store Cosign keys in a secure secrets manager; use Jenkins credentials of type 'Secret file'.
- Restrict which branches can auto-deploy (e.g., only `main` or `release/*`).
