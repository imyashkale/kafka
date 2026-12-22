# Kafka on Minikube (Strimzi)

Needs `minikube`, `kubectl`, `helm`, `curl` and `make`, with Docker running.

## Setup
```bash
make deploy     # start Minikube and install the Strimzi operator
make cluster    # deploy a single-node Kafka cluster
make topic      # create the topic in topic.yaml
make status     # check that everything is ready
```
In-cluster bootstrap server: `cluster-kafka-bootstrap.kafka:9092`

## Test
Run each in its own terminal:
```bash
make produce
make consume
```

## Uninstall
```bash
make uninstall      # delete everything in the kafka namespace, including data
make delete-crds    # optional: also delete the Strimzi CRDs
```

## Other commands
```bash
make help                                # list all commands
make update-chart CHART_VERSION=1.4.0    # replace the local Helm chart
```

## Settings
Override any variable at the top of the `Makefile`, for example:
```bash
make deploy MINIKUBE_MEMORY=5g
make produce TOPIC=test
```
> Keep `MINIKUBE_MEMORY` at 5g or below: Docker Desktop has about 5.9 GB.
>
> If you change `CLUSTER`, change the `strimzi.io/cluster` label in `topic.yaml` to match.
