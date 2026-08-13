# Generic ML API Helm Deployment Platform — Jenkins CI/CD

## 1. Assignment Objective

This project demonstrates a reusable MLOps deployment platform for deploying ML APIs to Kubernetes across Development, Staging and Production.

The main problem is environment-specific Kubernetes code duplication.

Instead of maintaining separate Kubernetes manifests for every environment, this solution uses:

- One generic Helm chart
- One base `values.yaml`
- Three environment-specific values files
- Jenkins for CI/CD
- A private OCI Helm repository
- Kubernetes Deployment and Service
- Horizontal Pod Autoscaling
- Optional Secret support
- Helm unit tests
- Terraform as an IaC consumption example
- A sample Python ML API

The core design principle is:

> Templates define the deployment contract. Values define the environment.

---

## 2. Architecture

```text
                    Developer / MLE
                          |
                       Git Push
                          |
                          v
                 +-------------------+
                 |       Jenkins     |
                 +-------------------+
                          |
              +-----------+-----------+
              |           |           |
              v           v           v
          Helm Lint   Helm Template  Unit Tests
              |           |           |
              +-----------+-----------+
                          |
                     Package Chart
                          |
                          v
               Private OCI Registry
                          |
              +-----------+-----------+
              |           |           |
              v           v           v
             DEV       STAGING       PROD
              |           |           |
       values-dev   values-staging values-prod
              |           |           |
              +-----------+-----------+
                          |
                     Kubernetes
                          |
                   +------+------+
                   |             |
                Service      Deployment
                                  |
                              ML API Pods
```

---

## 3. Repository Structure

```text
ml-api-helm-assignment/
├── Jenkinsfile
├── README.md
├── JENKINS_SETUP.md
├── Makefile
├── .helmignore
├── CONTRIBUTING.md
├── SECURITY.md
├── charts/
│   └── ml-api/
│       ├── Chart.yaml
│       ├── values.yaml
│       ├── values-dev.yaml
│       ├── values-staging.yaml
│       ├── values-prod.yaml
│       ├── templates/
│       │   ├── _helpers.tpl
│       │   ├── deployment.yaml
│       │   ├── service.yaml
│       │   ├── hpa.yaml
│       │   ├── secret.yaml
│       │   ├── serviceaccount.yaml
│       └── tests/
│           └── ml-api_test.yaml
├── app/
│   ├── app.py
│   ├── requirements.txt
│   └── Dockerfile
├── terraform/
│   └── main.tf
└── scripts/
    ├── local-deploy.sh
    └── validate-helm.sh
```

---

## 4. Why Helm?

Without Helm, the team might maintain:

```text
deployment-dev.yaml
deployment-staging.yaml
deployment-prod.yaml
service-dev.yaml
service-staging.yaml
service-prod.yaml
```

This quickly becomes difficult to maintain.

The proposed design is:

```text
templates/
    deployment.yaml
    service.yaml
    hpa.yaml

values-dev.yaml
values-staging.yaml
values-prod.yaml
```

The Kubernetes templates remain common. Only environment-specific values change.

This reduces configuration drift and makes the deployment process repeatable.

---

## 5. Generic Helm Chart

The chart is intentionally application-agnostic.

Configurable areas include:

- Container image and tag
- Replicas
- Container port
- Service type and port
- Environment variables
- Resource requests and limits
- Health probes
- Autoscaling
- Secrets
- Node selectors
- Tolerations
- Affinity
- Pod labels and annotations
- Security context
- Service account

An MLE therefore does not need to modify Kubernetes templates.

Example:

```yaml
image:
  repository: registry.example.com/ml/my-model-api
  tag: "1.4.0"

replicaCount: 2
```

is enough to deploy a different API.

---

## 6. Environment Configuration

### Development

- One replica by default
- Lower resource requests
- HPA enabled with a small range
- ClusterIP service

### Staging

- More resources
- Two minimum replicas
- Production-like configuration
- HPA enabled

### Production

- Three minimum replicas
- Higher resource limits
- HPA enabled
- Pod anti-affinity
- Optional secrets

The same templates are reused in all three environments.

---

## 7. Sample ML API

A minimal Flask application is included.

Endpoints:

```text
GET /
GET /health
GET /predict
```

Example:

```bash
curl http://127.0.0.1:8080/
```

Response:

```json
{
  "message": "Hello World",
  "environment": "dev",
  "model": "hello-world-model"
}
```

The `/predict` endpoint is deliberately simple. A real ML model can replace the implementation without changing the Helm deployment contract.

---

# 8. Jenkins CI/CD

Jenkins is the only CI/CD tool used in this submission.

The complete pipeline is represented by:

```text
Jenkinsfile
```

Pipeline:

```text
Git Push
   |
   v
Checkout
   |
   v
Helm Lint
   |
   v
Render Dev / Staging / Prod
   |
   v
Helm Unit Tests
   |
   v
Package Chart
   |
   v
Authenticate to Private OCI Registry
   |
   v
Publish Helm Chart
```

The pipeline publishes only from the `main` branch.

---

## 9. Jenkins Pipeline Stages

### Stage 1 — Checkout

Jenkins checks out the Git repository.

### Stage 2 — Helm Lint

```bash
helm lint charts/ml-api
```

This catches chart syntax and common configuration problems.

### Stage 3 — Render All Environments

Jenkins renders all three configurations:

```bash
helm template ml-api-dev ...
helm template ml-api-staging ...
helm template ml-api-prod ...
```

This prevents a chart change from being valid in one environment but broken in another.

### Stage 4 — Helm Unit Tests

The pipeline uses `helm-unittest`:

```bash
helm unittest charts/ml-api
```

### Stage 5 — Package

```bash
helm package charts/ml-api
```

Result:

```text
ml-api-0.1.0.tgz
```

### Stage 6 — Publish

The package is pushed to the private OCI repository:

```text
oci://registry.example.com/helm
```

---

## 10. Jenkins Credentials

Create a Jenkins credential:

```text
Kind: Username with password
ID: helm-registry
```

Example:

```text
Username: registry-user
Password: ********
```

The Jenkinsfile uses:

```groovy
withCredentials([
    usernamePassword(
        credentialsId: 'helm-registry',
        usernameVariable: 'REGISTRY_USER',
        passwordVariable: 'REGISTRY_PASSWORD'
    )
])
```

The registry credentials therefore never appear in source control.

### Recommended production approach

For cloud registries, prefer:

```text
Jenkins
   |
OIDC / Workload Identity
   |
Cloud IAM
   |
Private OCI Registry
```

instead of long-lived passwords.

---

## 11. Jenkins Agent Requirements

The Jenkins agent running the pipeline should have:

```text
Git
Helm 3
kubectl        # optional for integration testing
Docker         # optional if image build is added later
```

For consistency, a production implementation can use a containerized Jenkins agent with the required tooling.

---

## 12. Jenkins Setup

Create a Jenkins Pipeline job:

```text
New Item
   |
Pipeline
   |
Pipeline script from SCM
```

Set:

```text
SCM: Git
Script Path: Jenkinsfile
```

The full setup guide is included in:

```text
JENKINS_SETUP.md
```

---

## 13. Local Minikube Deployment

Prerequisites:

```bash
minikube start
helm version
kubectl version --client
```

Deploy:

```bash
helm upgrade --install ml-api-dev ./charts/ml-api   -f ./charts/ml-api/values-dev.yaml   -n ml-dev   --create-namespace
```

Verify:

```bash
kubectl get pods -n ml-dev
kubectl get svc -n ml-dev
```

---

## 14. Call API From Local PC

The Service defaults to:

```yaml
service:
  type: ClusterIP
```

Use port forwarding:

```bash
kubectl port-forward   -n ml-dev   svc/ml-api-dev-ml-api   8080:80
```

Then from the local PC:

```bash
curl http://127.0.0.1:8080/
```

Health:

```bash
curl http://127.0.0.1:8080/health
```

Expected:

```json
{
  "status": "ok"
}
```

Prediction:

```bash
curl http://127.0.0.1:8080/predict
```

Expected:

```json
{
  "prediction": "hello-world",
  "model": "hello-world-model"
}
```

This satisfies the requirement that the ML API is callable from the local machine.

---

## 15. Helm Unit Tests

Tests are provided using `helm-unittest`.

They cover:

- Deployment image repository/tag
- Replica count
- Service port
- Service target port
- HPA configuration
- Secret disabled behavior
- Secret enabled behavior

Run:

```bash
helm unittest charts/ml-api
```

---

## 16. Test Matrix

| Test | Expected Result |
|---|---|
| Helm lint | Pass |
| Dev template | Pass |
| Staging template | Pass |
| Production template | Pass |
| Deployment rendering | Pass |
| Service rendering | Pass |
| HPA rendering | Pass |
| Secret disabled | No Secret |
| Secret enabled | Secret created |
| Image override | Correct image |
| Resource configuration | Correct values |
| Health probe | `/health` |
| Helm test | API reachable |
| Local curl | HTTP 200 |

---

## 17. Autoscaling

The chart includes Kubernetes HPA.

Example:

```yaml
autoscaling:
  enabled: true
  minReplicas: 2
  maxReplicas: 10
  targetCPUUtilizationPercentage: 65
```

For ML APIs, CPU may not always be the best scaling signal.

A production implementation could scale on:

```text
Inference requests/second
Inference latency
Queue depth
GPU utilization
GPU memory utilization
```

Prometheus + custom metrics can be introduced later.

---

## 18. GPU Workloads

Although the sample API is CPU-based, the chart can support GPU workloads through values.

For example:

```yaml
resources:
  limits:
    nvidia.com/gpu: 1
```

and:

```yaml
nodeSelector:
  accelerator: nvidia
```

No Kubernetes template modification is required.

This allows the same deployment abstraction to support CPU inference, GPU inference, LLM serving and other ML workloads.

---

## 19. Secret Management

The chart supports optional Kubernetes Secrets.

However, real secrets should never be committed to Git.

Recommended production architecture:

```text
Cloud Secret Manager
        |
        v
External Secrets Operator
        |
        v
Kubernetes Secret
        |
        v
ML API
```

Possible backends:

- AWS Secrets Manager
- Azure Key Vault
- Google Secret Manager
- HashiCorp Vault

The repository only demonstrates the chart interface.

---

## 20. Version Control Strategy

Helm uses semantic versioning:

```text
MAJOR.MINOR.PATCH
```

Example:

```text
1.2.0
```

The application version and chart version are independent:

```yaml
version: 1.2.0
appVersion: "3.5.0"
```

A published chart version should be immutable.

Application images should also use immutable version tags rather than relying only on `latest`.

---

## 21. Terraform / IaC

Terraform is included under:

```text
terraform/main.tf
```

It demonstrates consuming the Helm chart through the Terraform Helm provider:

```text
Terraform
    |
Helm Provider
    |
Helm Release
    |
Kubernetes
```

The example is intentionally not connected to a real cloud environment.

Terraform can own:

```text
Cloud infrastructure
Kubernetes cluster
Networking
IAM
```

while Helm owns:

```text
Application Kubernetes resources
Deployment
Service
HPA
Configuration
```

---

## 22. Production Security

The chart includes:

- Non-root container
- Read-only root filesystem
- Dropped Linux capabilities
- Resource requests/limits
- Service account
- Optional secret support

Additional production controls should include:

- NetworkPolicies
- Pod Security Admission
- RBAC least privilege
- Image vulnerability scanning
- SBOM
- Image signing
- Admission policies
- Private registry
- External Secrets
- Workload Identity

---

## 23. Observability

A production ML API should expose:

```text
request_count
request_latency
error_count
model_version
prediction_count
```

For GPU inference:

```text
model_load_time
inference_latency
GPU_utilization
GPU_memory
batch_size
```

A possible stack:

```text
ML API
 |
OpenTelemetry
 |
Prometheus
 |
Grafana
```

---

## 24. GitOps Evolution

For production, Jenkins can remain responsible for:

```text
Build
Test
Package
Publish
```

while deployment is handled by GitOps:

```text
Jenkins
   |
   v
OCI Registry
   |
   v
GitOps Configuration
   |
   v
Argo CD
   |
   v
Kubernetes
```

This gives:

- Auditability
- Approval workflow
- Drift detection
- Git-based rollback
- Separation of duties

The MLE does not need direct production Kubernetes access.

---

## 25. Rollback

Check Helm history:

```bash
helm history ml-api-dev -n ml-dev
```

Rollback:

```bash
helm rollback ml-api-dev 1 -n ml-dev
```

This provides a simple deployment rollback mechanism.

---

## 26. MLE Experience

The goal is to make the MLE workflow minimal.

The MLE builds and pushes an image:

```text
my-api:1.4.0
```

Then changes only:

```yaml
image:
  repository: registry.example.com/ml/my-api
  tag: "1.4.0"
```

The common Kubernetes templates do not change.

This is the main productivity improvement delivered by the platform.

---

## 27. Key MLOps Principle

Avoid:

```text
deployment-dev.yaml
deployment-staging.yaml
deployment-prod.yaml
```

Prefer:

```text
deployment.yaml

values.yaml
values-dev.yaml
values-staging.yaml
values-prod.yaml
```

The template is the reusable platform contract.

The values file is the environment configuration.

---

## 28. Future Improvements

Possible extensions include:

### Progressive delivery

Argo Rollouts:

```text
10% -> 25% -> 50% -> 100%
```

### Model registry

Integrate MLflow to manage model versions.

### Model monitoring

Monitor:

```text
Data drift
Prediction drift
Model performance
Latency
Error rate
```

### Supply-chain security

Add to Jenkins:

```text
Trivy
Syft
Cosign
SBOM
Image signing
```

### ML-specific autoscaling

Use inference latency, request rate, queue depth or GPU metrics instead of CPU alone.

---

## 29. Commands Summary

### Lint

```bash
helm lint charts/ml-api
```

### Render Dev

```bash
helm template ml-api-dev charts/ml-api   -f charts/ml-api/values-dev.yaml
```

### Unit Tests

```bash
helm unittest charts/ml-api
```

### Package

```bash
helm package charts/ml-api
```

### Install Dev

```bash
helm upgrade --install ml-api-dev charts/ml-api   -f charts/ml-api/values-dev.yaml   -n ml-dev   --create-namespace
```

### Port Forward

```bash
kubectl port-forward   -n ml-dev   svc/ml-api-dev-ml-api   8080:80
```

### API

```bash
curl http://127.0.0.1:8080/
```

### Health

```bash
curl http://127.0.0.1:8080/health
```

### Helm Test

```bash
helm test ml-api-dev -n ml-dev
```

---

## 30. Final Design Summary

This submission demonstrates a platform-oriented MLOps approach rather than simply creating Kubernetes YAML.

The platform provides:

```text
                 Generic Helm Chart
                         |
          +--------------+--------------+
          |              |              |
         DEV          STAGING          PROD
          |              |              |
     Values File     Values File     Values File
          |              |              |
          +--------------+--------------+
                         |
                     Kubernetes
```

CI/CD is handled entirely by Jenkins:

```text
Git
 |
Jenkins
 |
 +--> Lint
 |
 +--> Render
 |
 +--> Unit Test
 |
 +--> Package
 |
 +--> Publish
 |
Private Helm OCI Registry
```

The result is a reusable deployment platform where MLEs can deploy different ML APIs by changing a minimal set of values instead of maintaining duplicated Kubernetes code.

The natural production evolution is:

```text
Jenkins -> Build/Test/Publish
              |
              v
        OCI Artifact Registry
              |
              v
           GitOps
              |
            Argo CD
              |
              v
          Kubernetes
```
