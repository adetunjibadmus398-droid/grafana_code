# Final health check
kubectl get pods --all-namespaces | Select-String -Pattern "Running|Ready"

# Test creating a new EBS volume
kubectl apply -f - <<EOF
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: test-final
  namespace: default
spec:
  accessModes:
    - ReadWriteOnce
  storageClassName: gp3-csi
  resources:
    requests:
      storage: 1Gi
EOF

# Should bind immediately
kubectl get pvc test-final -w

# Cleanup
kubectl delete pvc test-final