# Check Keycloak logs to ensure no database errors
kubectl logs -n autheo-dev dev-kc-keycloak-584d5b8698-rdxcp --tail=50

# Check PostgreSQL logs
kubectl logs -n autheo-dev dev-kc-postgresql-0 --tail=30

# Test database connectivity from Keycloak pod
kubectl exec -n autheo-dev dev-kc-keycloak-584d5b8698-rdxcp -- sh -c "nc -zv dev-kc-postgresql 5432"

# Check if Keycloak is responding on its port
kubectl exec -n autheo-dev dev-kc-keycloak-584d5b8698-rdxcp -- sh -c "curl -s http://localhost:8080/health || echo 'Health check endpoint not available'"

# Get the Keycloak service details
kubectl get svc -n autheo-dev dev-kc-keycloak

# Check if there's an ingress for Keycloak
kubectl get ingress -n autheo-dev

# Or check for Istio VirtualService
kubectl get virtualservice -n autheo-dev

# Check Istio gateway configuration
kubectl get gateway -n autheo-dev

kubectl get gateway -n istio-system

# Check if there's a VirtualService for Keycloak
kubectl get virtualservice -A | Select-String "keycloak"

# Check Istio ingress gateway service (this is your external entry point)
kubectl get svc -n istio-system istio-ingressgateway

# Check if Keycloak has a DestinationRule
kubectl get destinationrule -n autheo-dev