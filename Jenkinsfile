pipeline {
  agent any

  environment {
    APP_NAME = 'test-app'
    // Set in Jenkins: HARBOR_URL, HARBOR_USER, HARBOR_PASSWORD, HARBOR_PROJECT (optional, default library)
    // GITOPS_REPO_URL, GITOPS_BRANCH (default main), ArgoCD: ARGOCD_SERVER, ARGOCD_AUTH_TOKEN, ARGOCD_APP_NAME
    // COSIGN_PRIVATE_KEY (or COSIGN_KEY_PATH), COSIGN_PASSWORD; SONAR_HOST_URL, SONAR_TOKEN
    IMAGE_TAG = "${env.BUILD_NUMBER ?: 'latest'}"
  }

  stages {
    stage('Checkout') {
      steps {
        checkout scm
      }
    }

    stage('Install Dependencies') {
      steps {
        sh 'npm ci || npm install'
      }
    }

    stage('Run Tests') {
      steps {
        sh 'npm test'
      }
    }

    stage('Build Docker Image') {
      steps {
        script {
          def harborUrl = env.HARBOR_URL?.trim() ?: 'harbor.example.com'
          def project = env.HARBOR_PROJECT ?: 'library'
          env.IMAGE_REPO = "${harborUrl}/${project}/${APP_NAME}"
          env.IMAGE_FULL = "${env.IMAGE_REPO}:${IMAGE_TAG}"
        }
        sh "docker build -t ${env.IMAGE_FULL} ."
      }
    }

    stage('Trivy Vulnerability Scan') {
      steps {
        sh "trivy image --exit-code 0 --severity HIGH,CRITICAL --ignore-unfixed ${env.IMAGE_FULL} || true"
      }
    }

    stage('SonarQube Analysis') {
      steps {
        script {
          if (env.SONAR_HOST_URL) {
            def projectKey = env.SONAR_PROJECT_KEY ?: 'devsecops-paas-test-app'
            sh """
              curl -sSLo /tmp/sonar-scanner.zip \\
                'https://binaries.sonarsource.com/Distribution/sonar-scanner-cli/sonar-scanner-cli-4.8.0.2856-linux.zip' || true
              unzip -o /tmp/sonar-scanner.zip -d /tmp 2>/dev/null || true
              if [ -d /tmp/sonar-scanner-* ]; then
                /tmp/sonar-scanner-*/bin/sonar-scanner \\
                  -Dsonar.projectKey=${projectKey} \\
                  -Dsonar.sources=. \\
                  -Dsonar.host.url=${env.SONAR_HOST_URL} \\
                  -Dsonar.login=\${SONAR_TOKEN:-}
              else
                echo 'Sonar scanner not found; skipping.'
              fi
            """
          } else {
            echo 'SonarQube not configured (SONAR_HOST_URL); skipping.'
          }
        }
      }
    }

    stage('Push to Harbor') {
      steps {
        sh 'echo "${HARBOR_PASSWORD}" | docker login -u "${HARBOR_USER}" --password-stdin "${HARBOR_URL}"'
        sh "docker push ${env.IMAGE_FULL}"
        sh 'docker logout "${HARBOR_URL}" || true'
      }
    }

    stage('Sign Image with Cosign') {
      steps {
        script {
          if (env.COSIGN_PRIVATE_KEY || env.COSIGN_KEY_PATH) {
            writeFile file: 'cosign.key', text: env.COSIGN_PRIVATE_KEY ?: ''
            sh """
              chmod 600 cosign.key
              cosign sign --yes --key cosign.key ${env.IMAGE_FULL}
            """
            sh 'rm -f cosign.key'
          } else if (env.COSIGN_KEY_PATH) {
            sh "cosign sign --yes --key ${env.COSIGN_KEY_PATH} ${env.IMAGE_FULL}"
          } else {
            echo 'Cosign key not configured; skipping signing.'
          }
        }
      }
    }

    stage('Update GitOps Repository') {
      steps {
        script {
          def repoUrl = env.GITOPS_REPO_URL
          def branch = env.GITOPS_BRANCH ?: 'main'
          def appName = env.APP_NAME
          def valuesPath = "apps/${appName}/values.yaml"
          if (!repoUrl?.trim()) {
            echo 'GITOPS_REPO_URL not set; skipping GitOps update.'
            return
          }
          def imageRepo = env.IMAGE_REPO
          def imageTag = env.IMAGE_TAG
          sh """
            set -e
            export IMAGE_REPO='${imageRepo}'
            export IMAGE_TAG='${imageTag}'
            git config --global user.email 'jenkins@localhost'
            git config --global user.name 'Jenkins'
            REPO_DIR=\$(mktemp -d)
            git clone --branch '${branch}' --depth 1 '${repoUrl}' "\$REPO_DIR"
            cd "\$REPO_DIR"
            mkdir -p apps/${appName}
            if [ ! -f ${valuesPath} ]; then
              cat > ${valuesPath} << VALUESEOF
image:
  repository: \$IMAGE_REPO
  tag: \$IMAGE_TAG
resources:
  limits:
    cpu: "500m"
    memory: "512Mi"
  requests:
    cpu: "100m"
    memory: "128Mi"
env: []
ingress:
  enabled: false
  className: ""
  hosts: []
  tls: []
VALUESEOF
            else
              sed -i.bak 's|^  tag:.*|  tag: '\${IMAGE_TAG}'|' ${valuesPath}
              sed -i.bak 's|^  repository:.*|  repository: '\${IMAGE_REPO}'|' ${valuesPath}
              rm -f ${valuesPath}.bak
            fi
            git add ${valuesPath}
            git diff --staged --quiet || git commit -m "chore: set test-app image to ${imageTag}"
            git push origin '${branch}' || true
            rm -rf "\$REPO_DIR"
          """
        }
      }
    }

    stage('Trigger ArgoCD Sync') {
      steps {
        script {
          def argoServer = env.ARGOCD_SERVER
          def appName = env.ARGOCD_APP_NAME ?: env.APP_NAME
          if (!argoServer?.trim()) {
            echo 'ARGOCD_SERVER not set; skipping ArgoCD sync.'
            return
          }
          sh """
            if command -v argocd >/dev/null 2>&1; then
              argocd app sync '${appName}' --server '${argoServer}' --auth-token "\${ARGOCD_AUTH_TOKEN}" --insecure || true
            else
              curl -sSk -H "Authorization: Bearer \${ARGOCD_AUTH_TOKEN}" \
                "${argoServer}/api/v1/applications/${appName}/sync" -X POST || true
            fi
          """
        }
      }
    }
  }

  post {
    always {
      sh 'docker logout "${HARBOR_URL}" || true'
    }
  }
}
