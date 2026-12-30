# Lab 00 – Reference Checks

## Cluster shape

`kind.yaml` defines:

- `lab-ckne-kindnet`;
- one control-plane node;
- two worker nodes;
- Pod CIDR `10.244.0.0/16`;
- Service CIDR `10.96.0.0/16`;
- default kindnet CNI.

## Expected node view

```text
NAME                    STATUS   ROLES           INTERNAL-IP
lab-ckne-kindnet-control-plane Ready    control-plane   172.18.x.x
lab-ckne-kindnet-worker        Ready    <none>          172.18.x.x
lab-ckne-kindnet-worker2       Ready    <none>          172.18.x.x
```

Exact names and IPs can differ by kind version and Docker network state.

## Expected network model

- Cluster Pod range: `10.244.0.0/16`.
- Node Pod ranges: distinct child ranges, normally `/24`.
- Cluster Service range: `10.96.0.0/16`.
- Kubernetes API Service: an address inside `10.96.0.0/16`, normally `10.96.0.1`.
- Node internal IPs: Docker network addresses, not Pod IPs.

Check values instead of assuming them:

```bash
kubectl --context kind-lab-ckne-kindnet get nodes \
  -o custom-columns='NAME:.metadata.name,POD-CIDR:.spec.podCIDR'
kubectl --context kind-lab-ckne-kindnet get service kubernetes -o wide
```

## Networking components

- `kindnet-*` is a DaemonSet. It installs the default kind networking setup.
- `kube-proxy-*` implements Service forwarding in the default configuration.
- `coredns-*` answers cluster DNS queries.

The lab does not install Cilium. Later labs replace or extend this baseline.

## Workload verification

`netcheck` should reach `Running`. Its Pod IP should belong to the Pod CIDR
assigned to its node. The DNS test should resolve the Kubernetes Service name
to the `kubernetes` Service IP.
