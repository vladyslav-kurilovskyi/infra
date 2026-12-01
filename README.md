# infra

Terraform that deploys version `0.0.1` of the nextjs-version-app Helm chart into the `dev`
namespace on a local k3s cluster and exposes it through the k3s Traefik ingress.

Terraform creates two resources: the `dev` namespace and a Helm release `web` pulled from
`oci://ghcr.io/vladyslav-kurilovskyi/charts`. The chart is public, so no registry login is needed.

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
```

## Verify

```bash
curl -s "$(terraform output -raw app_url)/api/version" | jq
```

Expected: `app.version` is `0.1.0`, `chart.name` is `nextjs-version-app`, `chart.version` is
`0.0.1`. For example:

```console
$ curl -s http://192.168.100.53/api/version
{"app":{"name":"nextjs-version-app","version":"0.1.0"},"nextjs":{"version":"16.4.6"},"chart":{"name":"nextjs-version-app","version":"0.0.1"}}
```

`app_url` is the Traefik LoadBalancer IP, which on WSL2 is the first address from `hostname -I`.
`http://localhost` does not reach the k3s ingress on WSL2.

## Upgrade

Change `chart_version` in `dev.tfvars`, then:

```bash
terraform plan -var-file=dev.tfvars
terraform apply -var-file=dev.tfvars
```

The plan shows one in-place change to `helm_release.nextjs_version_app`. A version that is not
published fails at plan time. A release that does not become ready within 3 minutes is rolled back
(`atomic = true`), so the previous version keeps running.

## Teardown

```bash
terraform destroy -var-file=dev.tfvars
```

## Notes

- State is local and gitignored. A shared setup would use a remote backend with locking.
- If the `dev` namespace already exists, apply fails with "already exists". Import it with
  `terraform import kubernetes_namespace_v1.dev dev` or delete it first.

## Related repos

- [nextjs-version-app](https://github.com/vladyslav-kurilovskyi/nextjs-version-app): the app and
  its container image.
- [helm-charts](https://github.com/vladyslav-kurilovskyi/helm-charts): the chart this repo
  deploys.
