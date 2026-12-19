# Kafka on Minikube (Strimzi Helm Chart)

## Prerequisites
- `minikube`, `kubectl`, `helm` installed
- Minikube running: `minikube start`

> Docker Desktop has ~5.9 GB memory, so keep `--memory` ≤ 5g (e.g. `minikube start --memory=4g`).

## 1. Create namespace
```bash
kubectl create namespace kafka
```

## 2. Install Strimzi operator
```bash
helm install strimzi oci://quay.io/strimzi-helm/strimzi-kafka-operator -n kafka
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

## Uninstall
```bash
kubectl delete kafka my-cluster -n kafka
helm uninstall strimzi -n kafka
kubectl delete namespace kafka
```
