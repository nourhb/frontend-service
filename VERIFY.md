# Verify DevSecOps PaaS Test App Deployment

After the pipeline runs (Jenkins → build → Trivy → Sonar → Harbor → Cosign → GitOps update → ArgoCD sync), verify the app in the cluster.

## 1. Check pods and service

```bash
# List pods for test-app (adjust namespace/label if your ArgoCD app uses different release name)
kubectl get pods -n default -l app.kubernetes.io/name=test-app

# List service
kubectl get svc -n default -l app.kubernetes.io/name=test-app
```

## 2. View logs

```bash
# Pod logs (use pod name from get pods or use label)
kubectl logs -n default -l app.kubernetes.io/name=test-app --tail=50

# Or by pod name
kubectl logs -n default <pod-name> --tail=50
```

## 3. Test HTTP endpoint

The app serves `GET /` with response: `DevSecOps PaaS test app running`.

**Option A – port-forward**

```bash
# Get service name (e.g. default-test-app)
kubectl get svc -n default -l app.kubernetes.io/name=test-app

# Port-forward (service port 80 → local 8080)
kubectl port-forward -n default svc/default-test-app 8080:80
```

Then in another terminal:

```bash
curl http://localhost:8080/
# Expected: DevSecOps PaaS test app running
```

**Option B – from inside the cluster**

```bash
kubectl run curl --rm -it --restart=Never --image=curlimages/curl -- curl -s http://default-test-app.default.svc.cluster.local/
```

## 4. Health endpoint

```bash
kubectl port-forward -n default svc/default-test-app 8080:80
curl http://localhost:8080/health
# Expected: {"status":"ok","timestamp":"..."}
```

## 5. Confirm image and tag

```bash
kubectl get pods -n default -l app.kubernetes.io/name=test-app -o jsonpath='{.items[0].spec.containers[0].image}'
# Should match Harbor image:tag set by the pipeline (e.g. harbor.example.com/library/test-app:1)
```

## Summary commands (copy-paste)

```bash
kubectl get pods -n default -l app.kubernetes.io/name=test-app
kubectl get svc -n default -l app.kubernetes.io/name=test-app
kubectl logs -n default -l app.kubernetes.io/name=test-app --tail=20
kubectl port-forward -n default svc/default-test-app 8080:80
# then: curl http://localhost:8080/
```
