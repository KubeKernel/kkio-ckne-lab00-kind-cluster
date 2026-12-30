# Certified Kubernetes Network Engineer initial Lab — Lab 00 – Bootstrap a kind Cluster

## Goal

Create a three-node Kubernetes cluster with kind and Docker. Use the default
kindnet CNI. Verify nodes, kubeconfig, namespaces, Pod CIDR, Service CIDR,
CoreDNS, and a temporary workload. Kubernetes needs an internal DNS service for
Pod and Service name resolution.

This lab comes before lab01. It teaches the cluster baseline used by later
networking labs.

## Prerequisites

```text
kind v0.20+
kubectl v1.28+
kubectx + kubens (optional helpers; NOT installed in the CKNE exam — know the kubectl equivalents)
Docker Engine 24+
```

Docker must be running. These labs use real Docker Engine, not a Podman wrapper.

## Start

Run from this directory:

```bash
bash setup.sh
```

The script creates cluster `lab-ckne-kindnet` and context `kind-lab-ckne-kindnet`, then merges it into your kubeconfig. kind names its context `kind-<cluster>`. A kubeconfig is a file containing clusters, users, and contexts; a context selects one cluster, one user, and a default namespace, and `current-context` is the entry `kubectl` uses by default. `kubectx` and `kubens` are optional but very useful command-line tools to move easily between contexts and namespaces; they edit the active kubeconfig. The exam does not install them, so know the `kubectl` equivalents (`kubectl config use-context`, `kubectl config set-context --current --namespace`). You can use a private `KUBECONFIG` copy holding only this context to keep your normal kubeconfig untouched, or use your normal kubeconfig with `--context kind-lab-ckne-kindnet` as shown below.

It installs no external CNI. kind uses its default `kindnet` networking. `kind.yaml` sets the cluster Pod CIDR `10.244.0.0/16` and Service CIDR `10.96.0.0/16`. Because `disableDefaultCNI` is absent, kind installs kindnet; adding `disableDefaultCNI: true` would leave the nodes with no CNI until you install one.

## Task 1 – Inspect the configuration

Read `kind.yaml`. Identify:

- one control-plane node;
- two worker nodes;
- Pod CIDR `10.244.0.0/16`;
- Service CIDR `10.96.0.0/16`;
- default kindnet CNI because `disableDefaultCNI` is absent;
- Docker API server address `127.0.0.1` in `kind.yaml` (kind later publishes it with a Docker port mapping).

Check your tools:

```bash
kind version
kubectl version --client
sudo docker version --format 'Docker {{.Server.Version}}'
```

`sudo docker` talks to the host's rootful Docker daemon through its Unix socket `/var/run/docker.sock`; kind uses that same daemon to create the node containers and the `kind` network.

## Task 2 – Create the cluster

```bash
bash setup.sh
```

Expected result: three nodes become `Ready`, CoreDNS becomes available, and
`kubectl` uses context `kind-lab-ckne-kindnet`.

If the cluster already exists, the script reuses it and refreshes kubeconfig.

## Task 3 – Verify nodes and kubeconfig

Optionally use `kubectx`/`kubens` with a private `KUBECONFIG` copy (introduced on the earlier kubeconfig slide in the video; the script uses a temporary copy for you):

```bash
kubectx
kubectx kind-lab-ckne-kindnet
kubectx -c
kubens default
```

The exam environment does not include `kubectx` or `kubens`; make sure you can change context and namespace with `kubectl` alone:

```bash
kubectl config use-context kind-lab-ckne-kindnet
kubectl config set-context --current --namespace=default
```

Or use `--context` with your normal kubeconfig:

```bash
kubectl config get-contexts kind-lab-ckne-kindnet
kubectl config current-context
kubectl --context kind-lab-ckne-kindnet get nodes -o wide
kubectl --context kind-lab-ckne-kindnet cluster-info
```

`kubectl cluster-info` shows the API server at `127.0.0.1:<port>` because kind publishes
the control-plane container's port 6443 to a random host port through a Docker port
mapping (`apiServerAddress` in `kind.yaml`). That is a host-level mapping, not a
Kubernetes Service; a Kubernetes Service is a ClusterIP virtual address inside the cluster.

Questions:

1. Which node is the control plane?
2. Which nodes are workers?
3. Which internal IP does each node use?
4. Which container runtime does each node report?

Inspect the kind containers from the host:

```bash
sudo docker ps --filter 'name=lab-ckne-kindnet' --format 'table {{.Names}}\t{{.Status}}'
sudo docker network inspect kind --format '{{json .IPAM.Config}}'
sudo docker exec lab-ckne-kindnet-control-plane ip -br addr
sudo docker exec lab-ckne-kindnet-control-plane ip route
```

A kind node is a container running a Kubernetes node. Each container has its own Linux
network namespace: an isolated network stack with interfaces and routes. The Docker
underlay is the host-side Docker bridge network that connects the node containers. Its
default name is `kind` — the same word as the cluster tool — but it is just a Docker
network name and can be anything else. Docker's own `IPAM` (IP Address Management)
assigns that bridge subnet and the node containers' addresses, not Pod or Service IPs.
Kubernetes networking uses three address ranges: the node/underlay range (here the
Docker bridge subnet), the Pod CIDR, and the Service CIDR. Kubernetes namespaces
(`default`, `kube-system`) are different: they partition API objects inside one cluster.
A veth is a virtual cable pair connecting a Pod network namespace to the node's.

## Task 4 – Inspect cluster network ranges

Print each node Pod CIDR:

```bash
kubectl --context kind-lab-ckne-kindnet get nodes \
  -o custom-columns='NAME:.metadata.name,POD-CIDR:.spec.podCIDR'
```

Structure of the custom-columns expression:

```text
NodeList
+- items[]
   +- metadata.name        -> NAME column
   +- spec.podCIDR         -> POD-CIDR column
```

Read kubeadm's cluster configuration with `json`/`jq`:

```bash
kubectl --context kind-lab-ckne-kindnet -n kube-system get configmap kubeadm-config -o json \
  | jq -r '.data.ClusterConfiguration' | grep -E 'podSubnet|serviceSubnet'
```

Structure of the ConfigMap query:

```text
ConfigMap kubeadm-config
+- data
   +- ClusterConfiguration   YAML text stored as one string
      +- networking.podSubnet
      +- networking.serviceSubnet
```

Inspect the Kubernetes Service IP:

```bash
kubectl --context kind-lab-ckne-kindnet get service kubernetes \
  -o wide
```

Expected model:

- `kubeadm` is the bootstrap tool that turned each node image into a Kubernetes node and stored `podSubnet`/`serviceSubnet` in the `kubeadm-config` ConfigMap;
- the cluster Pod CIDR is `10.244.0.0/16`;
- the Kubernetes node IPAM controller in `kube-controller-manager` slices that range into one `/24` per node and records it in the Node object's `.spec.podCIDR`;
- `kindnet` on each node reads that `.spec.podCIDR` range and assigns local Pod IPs; it does not choose the per-node range itself;
- the cluster Service CIDR is `10.96.0.0/16`;
- the `kubernetes` Service receives the virtual ClusterIP `10.96.0.1`; it is the API server's in-cluster Service address, not the API server Pod's own IP. A ClusterIP is owned by no interface, and kube-proxy per-node DNAT rules rewrite it to a backend Pod IP.

The node Pod CIDR is not the same thing as the Docker bridge subnet. The Docker
network, node interfaces, and node routes show the underlay that carries traffic
between the kind containers.

These CIDRs are configurable, not magical: they must not overlap each other, the
node/underlay subnet, VPNs, or other clusters, and private RFC1918 ranges are typical.
`10.244.0.0/16`, `10.96.0.0/16`, and the Docker bridge subnet are just this lab's
chosen values.

## Task 5 – Inspect namespaces and system networking

```bash
kubectl --context kind-lab-ckne-kindnet get namespaces
kubectl --context kind-lab-ckne-kindnet -n kube-system get pods -o wide
kubectl --context kind-lab-ckne-kindnet -n kube-system get daemonset kindnet
kubectl --context kind-lab-ckne-kindnet get pods -A -o wide
```

Find the pods that provide:

- cluster DNS: CoreDNS, a normal Deployment behind Service `kube-dns` at `10.96.0.10`;
- node networking: kindnet, a DaemonSet on every node;
- service routing: kube-proxy, a DaemonSet on every node that programs per-node Service DNAT rules;
- control-plane components: API server (only client of etcd), scheduler (assigns Pods), controller manager (reconciles objects and node IPAM), and etcd (cluster state).

`kindnet` and `kube-proxy` are hostNetwork Pods: `hostNetwork: true` makes them share
the node container's network namespace and Docker-underlay IP (`172.18.x.x`), not a
PodCIDR IP, so they can program node routes and firewall rules. CoreDNS Pods are ordinary
Pods and show PodCIDR addresses.

## Task 6 – Deploy a temporary workload

Create the small demo heartbeat workload `netcheck` and inspect its placement and address:

```bash
kubectl --context kind-lab-ckne-kindnet create deployment netcheck \
  --image=busybox:1.36 -- /bin/sh -c \
  'while true; do echo netcheck-heartbeat; sleep 5; done'
kubectl --context kind-lab-ckne-kindnet rollout status deployment/netcheck --timeout=120s
kubectl --context kind-lab-ckne-kindnet get pods -o wide
```

You can run the same creation through `bash deploy-with-logs.sh`, which opens two
tmux panes: `setup-and-deploy.sh` creates the heartbeat Deployment and `tail-logs.sh`
follows its logs.

Test DNS from the cluster:

```bash
kubectl --context kind-lab-ckne-kindnet run dns-test \
  --image=busybox:1.36 \
  --restart=Never --rm -i -- \
  nslookup kubernetes.default.svc.cluster.local
```

Kubernetes needs an internal DNS service for Pod and Service name resolution.
`kubernetes.default.svc.cluster.local` means the API server's Service `kubernetes` in
namespace `default` under the cluster suffix `.svc.cluster.local`. Every Pod's
`/etc/resolv.conf` points at CoreDNS Service `kube-dns` at `10.96.0.10`; CoreDNS answers
the `kubernetes` Service ClusterIP `10.96.0.1`, the API server's in-cluster address, not
the API server Pod's own IP. In `nslookup`, `Server: 10.96.0.10` is the DNS server, while
`Address: 10.96.0.1` is the Service answer.

Questions:

1. Which Pod CIDR contains the `netcheck` Pod IP?
2. Which node hosts the Pod?
3. Which Service IP does DNS return for `kubernetes.default.svc.cluster.local`?

## Task 7 – Cleanup

Delete the temporary objects and cluster:

```bash
kubectl --context kind-lab-ckne-kindnet delete deployment netcheck --ignore-not-found
kind delete cluster --name lab-ckne-kindnet
```

The disposable context is removed. Do not print unrelated kubeconfig contexts.

## Reference

See [solution/answers.md](solution/answers.md) for expected checks and key
interpretations.

## Related CKNE modules

- **Prerequisite 00 – Linux Network Tools:** `ip`, `ping`, `tcpdump`, and kernel inspection.
- **Prerequisite 01 – IP Addressing and Routing:** Pod/Service CIDRs, subnetting, and longest-prefix match.
- **Prerequisite 07 – Cluster Network Design:** cluster network planes and CIDR planning.
- **Prerequisite 11 – Cilium Fundamentals:** why Lab 01 replaces this kindnet baseline with Cilium.
- **Lab 01 – Kubernetes CNI and Pod Networking:** the next lab.
