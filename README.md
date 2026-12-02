# infra

Runs the nextjs-version-app Helm chart in namespace `dev` on a local k3s cluster with Argo CD.

- `terraform/` bootstraps the platform: namespace `dev`, Argo CD, a repository entry for the
  public chart registry `ghcr.io/vladyslav-kurilovskyi/charts`, and a root Application.
- `apps/dev/` holds the Argo CD Applications that the root Application syncs. The chart version
  running in `dev` is the `targetRevision` in `apps/dev/nextjs-version-app.yaml`.

The first commit of `apps/dev/` pins chart `0.0.1`, deployed into `dev` by the IaC bootstrap.
Later versions are set only by the release flow below.

## Release flow

1. A push to `main` in
   [nextjs-version-app](https://github.com/vladyslav-kurilovskyi/nextjs-version-app) bumps the app
   version, publishes the image, tags it, and notifies `helm-charts`.
2. [helm-charts](https://github.com/vladyslav-kurilovskyi/helm-charts) sets `appVersion`, bumps
   the chart version, publishes the chart, tags it, and notifies this repo. A chart change pushed
   to `helm-charts` starts here.
3. The `deploy-dev` workflow in this repo receives the `chart-released` event, sets
   `targetRevision` to the new chart version, and commits
   `chore(dev): deploy chart X.Y.Z` as `github-actions[bot]`.
4. Argo CD polls this repo every 30 seconds, picks up the commit, and syncs `dev`.

This repo needs no extra secret: it only receives events and pushes with the built-in
`GITHUB_TOKEN`. To redeploy a published chart version by hand, run the workflow with
`gh workflow run deploy-dev.yml -f chart_version=X.Y.Z`.

## Prerequisites

- Terraform 1.17.2
- kubectl, curl, jq
- k3s with its default Traefik ingress:

```bash
curl -sfL https://get.k3s.io | sh -
mkdir -p ~/.kube
sudo cp /etc/rancher/k3s/k3s.yaml ~/.kube/config
sudo chown "$(id -u):$(id -g)" ~/.kube/config
kubectl get nodes
```

The providers read `~/.kube/config` with context `default`. Override with
`-var kubeconfig_path=...` or `-var kube_context=...` if your setup differs.

## Apply

```bash
cd terraform
terraform init
terraform apply -var-file=dev.tfvars
kubectl -n argocd get applications
```

Both `root` and `nextjs-version-app-dev` should become `Synced` and `Healthy` within a minute or
two.

On WSL2, pods cannot reach the internet through the host NAT, so the Argo CD repo server runs on
the host network (ports 18081 and 18084) to fetch from GitHub and GHCR.

## Verify

```bash
curl -s "$(terraform output -raw app_url)/api/version" | jq
```

or through a port-forward:

```bash
kubectl -n dev port-forward svc/web-nextjs-version-app 8080:80
curl -s http://127.0.0.1:8080/api/version | jq
```

`/api/version` reports the app version and the chart version from `apps/dev/`.

`app_url` is the Traefik LoadBalancer IP, which on WSL2 is the first address from `hostname -I`.
`http://localhost` does not reach the k3s ingress on WSL2.

## Argo CD UI

```bash
terraform output -raw argocd_admin_password | bash
kubectl -n argocd port-forward svc/argocd-server 8081:443
```

Open `https://localhost:8081` and log in as `admin` with the printed password. The certificate is
self-signed. The UI is not exposed outside the machine.

## Teardown

```bash
kubectl -n argocd delete application root --wait
terraform destroy -var-file=dev.tfvars
```

Deleting `root` first lets the Argo CD finalizers remove the dev Application and its resources
while Argo CD is still running.

## Notes

- State is local and gitignored. A shared setup would use a remote backend with locking.
- If the `dev` namespace already exists, apply fails with "already exists". Import it with
  `terraform import kubernetes_namespace_v1.dev dev` or delete it first.

## Related repos

- [nextjs-version-app](https://github.com/vladyslav-kurilovskyi/nextjs-version-app): the app and
  its container image.
- [helm-charts](https://github.com/vladyslav-kurilovskyi/helm-charts): the chart this repo
  deploys.
