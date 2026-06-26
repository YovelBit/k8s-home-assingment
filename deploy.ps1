kubectl apply -f manifests/namespace.yaml
kubectl apply -f manifests/

Write-Host "Waiting for pods to be ready..."
kubectl wait --for=condition=ready pod -l app=webapp -n webapp --timeout=120s

minikube service webapp-svc -n webapp
