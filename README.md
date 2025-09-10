# Minikube + Ingress Routing — devops-assignment

**Goal:**
Set up Minikube, deploy two simple HTTP services (blue & green), expose them via a single NGINX Ingress using path-based routing on host `dev.local`, make the host resolvable on your machine, and validate routing with a small Linux script that produces a short report.

---

## Repo layout

```
devops-assignment/
├─ README.md
├─ k8s/
│  ├─ 00-namespace.yaml
│  ├─ 10-deploy-blue.yaml
│  ├─ 11-svc-blue.yaml
│  ├─ 20-deploy-green.yaml
│  ├─ 21-svc-green.yaml
│  └─ 30-ingress.yaml
├─ scripts/
│  ├─ setup-minikube.sh        # create cluster, enable ingress
│  ├─ hosts-map.sh             # map dev.local to minikube IP (idempotent; backups /etc/hosts)
│  └─ validate.sh              # curl /blue and /green, gather status + latency → /tmp/ingress_report.txt
└─ .git/                       # local repo with meaningful commits
```

---

## Prerequisites

* Linux (instructions assume a Linux workstation)
* Docker (or a machine that supports the Docker driver)
* minikube (v1.30+ recommended)
* kubectl (v1.24+ recommended)
* sudo access (for writing `/etc/hosts`)

Install quick hints:

```bash
# Debian/Ubuntu example (adjust for your OS)
# docker: follow Docker docs
# minikube:
curl -LO https://storage.googleapis.com/minikube/releases/latest/minikube-linux-amd64 &&
sudo install minikube-linux-amd64 /usr/local/bin/minikube
# kubectl:
curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl" &&
sudo install kubectl /usr/local/bin/kubectl
```

---

## Quick start (one-liners)

From the repo root:

```bash
# 1. Start minikube
sudo bash scripts/setup-minikube.sh

# 2. Apply k8s manifests
kubectl apply -f k8s/

# 3. Map dev.local to minikube IP (requires sudo)
sudo bash scripts/hosts-map.sh

# 4. Validate (creates /tmp/ingress_report.txt)
bash scripts/validate.sh

# 5. View report
cat /tmp/ingress_report.txt
```

---

## What the scripts do

### `scripts/setup-minikube.sh`

* Starts minikube (Docker driver by default if available).

### `scripts/hosts-map.sh`

* Fetches Minikube IP with `minikube ip`.
* Backs up `/etc/hosts` to `/etc/hosts.bak-<timestamp>` (idempotent; only when change required).
* Uses a safe write (`sudo tee`) and updates or appends a single line: `<MINIKUBE_IP> dev.local`.
* Re-runnable without creating duplicate entries.

### `scripts/validate.sh`

* Performs 10 `curl` requests to each path:

  * `http://dev.local/blue`
  * `http://dev.local/green`
* Uses: `curl -s -o /dev/null -w "%{http_code} %{time_total}\n"` to collect HTTP status and latency per request.
* Aggregates min/avg/max latency and counts non-200 responses per endpoint using `awk`.
* Writes a neat summary to `/tmp/ingress_report.txt` including per-endpoint stats and raw samples.

---

## Kubernetes manifests (what you'll find in `k8s/`)

* **00-namespace.yaml** — Namespace `devops-assignment`.

* **10-deploy-blue.yaml** — Deployment `blue` using `gcr.io/google-samples/hello-app:1.0`:

  * replicas: 1
  * containerPort: 8080
  * readinessProbe & livenessProbe: HTTP GET `/` on container port
  * resources: requests `50m/64Mi`, limits `100m/128Mi`

* **11-svc-blue.yaml** — ClusterIP service `svc-blue` selecting Deployment `blue` on port 80 -> targetPort 8080.

* **20-deploy-green.yaml** — Deployment `green` using `gcr.io/google-samples/hello-app:2.0` (same probes/resources as blue).

* **21-svc-green.yaml** — ClusterIP service `svc-green`.

* **30-ingress.yaml** — Ingress (kubernetes.io/ingress.class: nginx) with host `dev.local` and two path rules:

  * `/blue` → `svc-blue:80`
  * `/green` → `svc-green:80`

> The nginx ingress from minikube expects services to return a 200 on the configured paths. The sample hello-app images respond on `/` so path routing to each service will return 200.

---

## Example `validate.sh` output (what to expect in `/tmp/ingress_report.txt`)
rt saved at /tmp/ingress_report.txt
[ec2-user@ip-172-31-26-99 scripts]$ cat /tmp/ingress_report.txt
Ingress Validation Report
=========================

Testing /blue ...
Summary for /blue:
  Non-200 responses: 0
  Min latency: 0.001301 s
  Avg latency: .00167900000000000000 s
  Max latency: 0.003634 s

Testing /green ...
Summary for /green:
  Non-200 responses: 0
  Min latency: 0.001173 s
  Avg latency: .00155000000000000000 s
  Max latency: 0.002255 s
[ec2-user@ip-172-31-26-99 scripts]$

## Security & cleanup

To delete everything and stop minikube:

```bash
kubectl delete -f k8s/ --ignore-not-found
minikube stop && minikube delete
```

Restore `/etc/hosts` from the backup created by `hosts-map.sh` if required:

```bash
sudo cp /etc/hosts.bak-<timestamp> /etc/hosts
