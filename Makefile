MINIKUBE_PROFILE ?= minikube
MINIKUBE_MEMORY  ?= 4g
NAMESPACE        ?= kafka
RELEASE          ?= strimzi
CHART            ?= ./strimzi-kafka-operator
TIMEOUT          ?= 300s
CLUSTER          ?= cluster
TOPIC            ?= todo
CHART_VERSION    ?= 1.4.0
CLUSTER_MANIFEST ?= https://strimzi.io/examples/latest/kafka/kafka-single-node.yaml

KUBECTL = kubectl --context $(MINIKUBE_PROFILE) -n $(NAMESPACE)

.DEFAULT_GOAL := deploy

.PHONY: deploy
deploy: ## Start Minikube and install the Strimzi operator from the local Helm chart
	minikube start -p $(MINIKUBE_PROFILE) --memory=$(MINIKUBE_MEMORY)
	helm upgrade --install $(RELEASE) $(CHART) \
		--kube-context $(MINIKUBE_PROFILE) \
		--namespace $(NAMESPACE) --create-namespace
	kubectl --context $(MINIKUBE_PROFILE) -n $(NAMESPACE) \
		rollout status deployment/strimzi-cluster-operator --timeout=$(TIMEOUT)

.PHONY: cluster
cluster: ## Deploy the single-node Kafka cluster and wait until it is ready
	curl -fsSL $(CLUSTER_MANIFEST) | sed 's/my-cluster/$(CLUSTER)/g' | $(KUBECTL) apply -f -
	$(KUBECTL) wait kafka/$(CLUSTER) --for=condition=Ready --timeout=$(TIMEOUT)

.PHONY: topic
topic: ## Create the topic defined in topic.yaml
	$(KUBECTL) apply -f topic.yaml
	$(KUBECTL) wait -f topic.yaml --for=condition=Ready --timeout=$(TIMEOUT)

.PHONY: status
status: ## Show the Helm release, Kafka cluster, topics and pods
	helm list --kube-context $(MINIKUBE_PROFILE) -n $(NAMESPACE)
	$(KUBECTL) get kafka,kafkatopic,pods

.PHONY: produce
produce: ## Type messages into TOPIC (Ctrl+C to exit)
	$(KUBECTL) exec -it $(CLUSTER)-dual-role-0 -- \
		bin/kafka-console-producer.sh --bootstrap-server localhost:9092 --topic $(TOPIC)

.PHONY: consume
consume: ## Read TOPIC from the beginning (Ctrl+C to exit)
	$(KUBECTL) exec -it $(CLUSTER)-dual-role-0 -- \
		bin/kafka-console-consumer.sh --bootstrap-server localhost:9092 --topic $(TOPIC) --from-beginning

.PHONY: update-chart
update-chart: ## Replace the local chart with CHART_VERSION from the OCI registry
	rm -rf strimzi-kafka-operator
	helm pull oci://quay.io/strimzi-helm/strimzi-kafka-operator --version $(CHART_VERSION) --untar

.PHONY: uninstall
uninstall: ## Delete the topics, cluster, operator and namespace (all Kafka data is lost)
	$(KUBECTL) delete kafkatopic --all
	$(KUBECTL) delete kafka $(CLUSTER) --ignore-not-found
	helm uninstall $(RELEASE) --kube-context $(MINIKUBE_PROFILE) -n $(NAMESPACE) --ignore-not-found
	kubectl --context $(MINIKUBE_PROFILE) delete namespace $(NAMESPACE) --ignore-not-found

.PHONY: delete-crds
delete-crds: ## Delete the Strimzi CRDs, which Helm leaves behind (run after uninstall)
	kubectl --context $(MINIKUBE_PROFILE) delete -f $(CHART)/crds/ --ignore-not-found

.PHONY: help
help: ## List the available commands
	@awk -F ':.*## ' '/^[a-z-]+:.*## / {printf "  %-14s %s\n", $$1, $$2}' $(MAKEFILE_LIST)
