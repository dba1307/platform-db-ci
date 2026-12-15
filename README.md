# Self-Service PostgreSQL Platform (CI/CD, IaC, Kubernetes, GitOps & Observability)

An end-to-end Internal Developer Platform (IDP) reference implementation demonstrating how stateful PostgreSQL workloads are packaged, validated, provisioned, deployed, and monitored using cloud-native Platform Engineering practices.

---

## Architecture Overview

```text
                       ┌─────────────────────────────────────────────┐
                       │             GitHub Repository               │
                       │  (docker/ | terraform/ | k8s/ | charts/)    │
                       └──────────────────────┬──────────────────────┘
                                              │ Pull Request / Merge to main
                      ┌───────────────────────┴───────────────────────┐
                      ▼                                               ▼
      ┌───────────────────────────────┐               ┌───────────────────────────────┐
      │     GitHub Actions (CI)       │               │        Argo CD (GitOps)       │
      │  • Docker build & SQL test    │               │  • Polls main branch          │
      │  • Terraform fmt & plan       │               │  • Auto-syncs & self-heals    │
      │  • K8s kubeconform validation │               │  • Multi-release Helm deploys │
      │  • Helm chart linting         │               └───────────────┬───────────────┘
      └───────────────────────────────┘                               │ Pulls & Reconciles
                                                                      ▼
┌─────────────────────────────────────────────────────────────────────────────────────────────────┐
│                                   Kubernetes Cluster (kind)                                     │
│                                                                                                 │
│  ┌──────────────────────────────┐   ┌────────────────────────────────────────────────────────┐  │
│  │  StatefulSet: postgres-0     │   │  Helm Release: orders-db-0 (PostgreSQL 17)             │  │
│  │  • Raw K8s Manifests (k8s/)  │   │  ┌───────────────────────┐  ┌───────────────────────┐  │  │
│  │  • PersistentVolumeClaim     │   │  │   PostgreSQL 17       │  │  postgres-exporter    │  │  │
│  └──────────────────────────────┘   │  │   (StatefulSet + PVC) │  │  Sidecar (:9187)      │  │  │
│                                     │  └───────────────────────┘  └───────────┬───────────┘  │  │
│                                     └─────────────────────────────────────────┼──────────────┘  │
│                                                                               │ Scrapes (:9187) │
│                                                                               ▼                 │
│                                                              ┌───────────────────────────────┐  │
│                                                              │   Prometheus & Grafana        │  │
│                                                              │   • ServiceMonitor discovery  │  │
│                                                              │   • Live DB & Cluster metrics │  │
│                                                              └───────────────────────────────┘  │
└─────────────────────────────────────────────────────────────────────────────────────────────────┘
```

---

## Repository Structure

```text
platform-db-ci/
├── .github/workflows/          # Path-filtered CI pipelines
│   ├── test-db.yml             # Builds custom Postgres image & verifies SQL schema init
│   ├── terraform-ci.yml        # Enforces terraform fmt, validate, and plan checks
│   ├── k8s-ci.yml              # Validates Kubernetes manifests with kubeconform
│   └── helm-ci.yml             # Lints reusable Helm charts with helm lint
├── docker/                     # Custom PostgreSQL container image
│   ├── Dockerfile              # Extends postgres:16 with automated init scripts
│   └── init.sql                # Database audit schema & seed initialization
├── terraform/                  # Declarative Infrastructure as Code
│   ├── main.tf                 # Docker provider, volumes, and container resources
│   ├── variables.tf            # Parameterized inputs with sensitive password masking
│   └── outputs.tf              # Connection strings and resource outputs
├── k8s/                        # Base Kubernetes manifests
│   ├── 01-secret.yaml          # Decoupled database credentials
│   ├── 02-service.yaml         # Headless Service for stable StatefulSet DNS
│   └── 03-statefulset.yaml     # StatefulSet with volumeClaimTemplates (PVC)
├── charts/postgres-platform/   # Self-service Helm Chart for multi-tenant DBs
│   ├── Chart.yaml              # Chart metadata & versioning
│   ├── values.yaml             # Configurable defaults (image tag, storage, DB name)
│   └── templates/              # Parameterized Secret, StatefulSet & ServiceMonitor
└── gitops/                     # Declarative Argo CD Application manifests
    ├── argocd-app.yaml         # Syncs base k8s/ manifests
    ├── argocd-orders-db.yaml   # Deploys isolated PG 17 Helm release (orders-db)
    └── argocd-monitoring.yaml  # Deploys kube-prometheus-stack (Prometheus + Grafana)
```

---

## Key Platform Capabilities Demonstrated

* **Continuous Integration (GitHub Actions):** Least-privilege (`permissions: contents: read`), path-filtered workflows that gate every Pull Request with automated container integration tests, Terraform formatting/plan checks, Kubernetes schema validation, and Helm linting.
* **Infrastructure as Code (Terraform):** Idempotent resource management separating configuration (`variables.tf`) from resource logic (`main.tf`) with sensitive variable masking.
* **Stateful Orchestration (Kubernetes & Helm):** Production-patterned `StatefulSet` deployments using `PersistentVolumeClaims` to decouple compute from storage, packaged into a reusable Helm chart (`postgres-platform`) for self-service database provisioning.
* **Pull-Based GitOps (Argo CD):** Automated drift detection, self-healing (`selfHeal: true`), resource pruning (`prune: true`), and multi-application lifecycle management without exposing cluster credentials to external CI runners.
* **Full-Stack Observability (Prometheus & Grafana):** Automated metrics discovery using a `postgres_exporter` sidecar container and Prometheus Operator `ServiceMonitor` CRDs.

---

## Quick Start (Local Reproduction)

### Prerequisites
* [Docker Desktop](https://docker.com)
* [kind](https://k8s.io), [kubectl](https://kubernetes.io), [Helm](https://helm.sh), and [Terraform](https://hashicorp.com)

### 1. Create a Local Multi-Node Kubernetes Cluster
```bash
cat << 'EOF' | kind create cluster --name platform-lab --config=-
kind: Cluster
apiVersion: kind.x-k8s.io/v1alpha4
nodes:
  - role: control-plane
  - role: worker
EOF
```

### 2. Install Argo CD
```bash
kubectl create namespace argocd
kubectl apply -n argocd --server-side --force-conflicts -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml
```

### 3. Bootstrap GitOps Applications
```bash
kubectl apply -f gitops/argocd-monitoring.yaml
kubectl apply -f gitops/argocd-app.yaml
kubectl apply -f gitops/argocd-orders-db.yaml
```

### 4. Access Dashboards
* **Argo CD UI:** `kubectl port-forward svc/argocd-server -n argocd 8081:443` → `https://localhost:8081`
* **Grafana UI:** `kubectl port-forward svc/monitoring-grafana -n monitoring 3000:80` → `http://localhost:3000` (Import Community Dashboard **ID `9628`** for PostgreSQL telemetry)

