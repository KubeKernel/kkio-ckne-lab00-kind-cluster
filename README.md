# CKNE Lab 00 — Bootstrap a kind Cluster with kindnet

Hands-on lab for the **Certified Kubernetes Network Engineer (CKNE)** course:
build a three-node Kubernetes cluster with kind, Docker, and the default kindnet
CNI, then inspect its nodes, kubeconfig, Pod and Service ranges, CoreDNS, and a
temporary workload.

## Contents

- `tasks.md` — the hands-on tasks and reference commands.
- `kind.yaml` — the three-node cluster definition (one control plane, two workers).
- `setup.sh` — creates or reuses the cluster, merges its context, and waits for readiness.
- `common-docker.sh` — shared helpers used by `setup.sh`.
- `deploy-with-logs.sh`, `setup-and-deploy.sh`, `tail-logs.sh` — optional live-log helper for Task 6.
- `tmux-split-run.sh` — nested tmux helper used by `deploy-with-logs.sh`.
- `solution/answers.md` — reference checks for the lab.

## Requirements

```text
Docker Engine 24+
kind v0.20+
kubectl v1.28+
kubectx + kubens (optional helpers; NOT installed in the CKNE exam — know the kubectl equivalents)
tmux (for deploy-with-logs.sh)
```

Docker must be running. The scripts use the real Docker Engine with `sudo`, not
a Podman wrapper.

`kubectx` and `kubens` are optional helpers. The CKNE exam does not install them,
so know the `kubectl` equivalents: `kubectl config use-context` and
`kubectl config set-context --current --namespace`.

## Run

From this directory:

```bash
bash setup.sh
```

Then follow [`tasks.md`](tasks.md).

To clean up:

```bash
kubectl --context kind-lab-ckne-kindnet delete deployment netcheck --ignore-not-found
kind delete cluster --name lab-ckne-kindnet
```

The video, recordings, slides, narration scripts, and rendering configuration
live outside this repository.

## Trademarks

Linux® is the registered trademark of Linus Torvalds in the U.S. and other
countries. Kubernetes® and CKNE are trademarks or registered trademarks of The
Linux Foundation. KubeKernel is not affiliated with, sponsored by, or endorsed
by The Linux Foundation or the Cloud Native Computing Foundation.
