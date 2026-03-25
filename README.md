# Set up
I'm using k3d so to reproduce the environment locally you should follow these steps:
1. Set up clusters
`k3d cluster create dev-global-cluster-0 --port "8080:80@loadbalancer"`
`k3d cluster create prd-global-cluster-5 --port "8081:80@loadbalancer"`
2. Install ArgoCD
```kubectl config use-context k3d-dev-global-cluster-0
kubectl create namespace argocd
kubectl apply -n argocd -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml

In case of errors for second time run with following flags:
kubectl apply --server-side --force-conflicts -n argocd

kubectl wait --for=condition=available deployment/argocd-server -n argocd --timeout=120s
```
The same for prd-global
`kubectl config use-context k3d-prd-global-cluster-5`
...steps above

3. Access the ArgoCD UI
kubectl port-forward svc/argocd-server -n argocd 9090:443
Retrieve password
kubectl get secret argocd-initial-admin-secret -n argocd \
  -o jsonpath="{.data.password}" | base64 -d && echo

4. If you don't have argo cd then install it with your package manager or
(linux)
curl -sSL -o argocd https://github.com/argoproj/argo-cd/releases/latest/download/argocd-linux-amd64
chmod +x argocd && sudo mv argocd /usr/local/bin/

# Login
argocd login localhost:9090 --username admin --insecure

5. Register clusters in argocd in their uis
# Dev cluster
argocd cluster add k3d-dev-global-cluster-0 --insecure
# Prd cluster
argocd cluster add k3d-prd-global-cluster-5 --insecure

6. Replace cluster URLs
In argocd/applicationset.yaml

7. Apply projects and application set
kubectl config use-context k3d-dev-global-cluster-0

kubectl apply -f argocd/projects.yaml
kubectl apply -f argocd/applicationset.yaml

8. Check whether works
argocd app list

# dev
kubectl config use-context k3d-dev-global-cluster-0
kubectl get pods -n spring-boot-api-dev
# prd
kubectl config use-context k3d-prd-global-cluster-5
kubectl get pods -n spring-boot-api-prd

