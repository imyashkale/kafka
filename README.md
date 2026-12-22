# Kafka on Minikube (Strimzi Helm Chart, local copy)

## Prerequisites
- `minikube`, `kubectl`, `helm` installed
- Minikube running: `minikube start`

> Docker Desktop has ~5.9 GB memory, so keep `--memory` ≤ 5g (e.g. `minikube start --memory=4g`).

## 1. Create namespace
```bash
kubectl create namespace kafka
```

## 2. Install Strimzi operator

### 2a. Download the chart
The chart is already committed at `strimzi-kafka-operator/`. Run this only to refresh it or move to a new version (delete the old folder first):
```bash
helm pull oci://quay.io/strimzi-helm/strimzi-kafka-operator --version 1.4.0 --untar
```

### 2b. Install from the local directory
```bash
helm install strimzi ./strimzi-kafka-operator -n kafka
```

**Status check** — the rollout takes a while; this waits until the operator is ready:
```bash
kubectl rollout status deployment/strimzi-cluster-operator -n kafka
```

## 3. Deploy single-node Kafka cluster
```bash
kubectl apply -n kafka -f https://strimzi.io/examples/latest/kafka/kafka-single-node.yaml
```

**Status check** — the cluster takes a few minutes to start; this waits until Kafka is ready:
```bash
kubectl wait kafka/my-cluster --for=condition=Ready --timeout=300s -n kafka
```

## 4. Verify
```bash
kubectl get pods -n kafka
```
Bootstrap server (in-cluster): `my-cluster-kafka-bootstrap.kafka:9092`

## 5. Test (optional)
```bash
# Producer — type messages, Ctrl+C to exit
kubectl exec -it my-cluster-dual-role-0 -n kafka -- \
  bin/kafka-console-producer.sh --bootstrap-server localhost:9092 --topic test

# Consumer
kubectl exec -it my-cluster-dual-role-0 -n kafka -- \
  bin/kafka-console-consumer.sh --bootstrap-server localhost:9092 --topic test --from-beginning
```

## Switching an existing OCI install to the local chart
If the operator was installed earlier straight from `oci://...`, reinstall it from the local chart.

First see what's there now:
```bash
helm list -n kafka
```
- A `strimzi` release is listed → run every command below.
- Nothing is listed (the release was already removed) → skip `helm uninstall` and start at `helm install`.

```bash
helm uninstall strimzi -n kafka
helm install strimzi ./strimzi-kafka-operator -n kafka
kubectl rollout status deployment/strimzi-cluster-operator -n kafka
```
> `helm uninstall` leaves the CRDs (from the chart's `crds/` folder) and the `my-cluster` Kafka resource in place. The Kafka pods keep running, but no operator manages them until the reinstall finishes. Because the CRDs already exist, `helm install` skips the chart's `crds/` folder, and the new operator picks up `my-cluster` without restarting the broker.

**Verify** — the release should come from the local chart, and the cluster should still be ready:
```bash
helm list -n kafka            # CHART: strimzi-kafka-operator-1.4.0
kubectl get kafka -n kafka    # my-cluster READY True
```

## Uninstall
```bash
kubectl delete kafka my-cluster -n kafka
helm uninstall strimzi -n kafka
kubectl delete namespace kafka
```
> Helm never deletes CRDs. To remove the Strimzi CRDs as well: `kubectl delete -f strimzi-kafka-operator/crds/`
