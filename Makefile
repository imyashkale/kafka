MINIKUBE_PROFILE ?= minikube
MINIKUBE_MEMORY  ?= 4g
NAMESPACE        ?= kafka
RELEASE          ?= strimzi
CHART            ?= ./strimzi-kafka-operator
TIMEOUT          ?= 300s

.DEFAULT_GOAL := deploy

.PHONY: deploy
deploy: ## Start Minikube and install the Strimzi operator from the local Helm chart
	minikube start -p $(MINIKUBE_PROFILE) --memory=$(MINIKUBE_MEMORY)
	helm upgrade --install $(RELEASE) $(CHART) \
		--kube-context $(MINIKUBE_PROFILE) \
		--namespace $(NAMESPACE) --create-namespace
	kubectl --context $(MINIKUBE_PROFILE) -n $(NAMESPACE) \
		rollout status deployment/strimzi-cluster-operator --timeout=$(TIMEOUT)
