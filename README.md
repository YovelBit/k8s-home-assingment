HOW TO RUN USING MINIKUBE:
1. download the latest minikube version from the official website and install it.
2. download the repository from git
3. open the folder downloaded and go to the manifests folder
4. right click an empty space in the folder and click the option to open in powershell
5. run the command: minikube start - if you have vm enabled on your machine
    - if not, you can use docker, download and run docker desktop, and run the command: minikube start --driver=docker
6. run the following commands to apply the configuration files, or use the simple script deploy.ps1 in the root folder:
    - kubectl apply -f namespace.yaml
    - kubectl apply -f configmap.yaml
    - kubectl apply -f secret.yaml
    - kubectl apply -f postgres-statefulset.yaml
    - kubectl apply -f postgres-service.yaml
    - kubectl apply -f webapp-deployment.yaml
    - kubectl apply -f webapp-service.yaml
7. now that all of the components are in place, to be able to access the application from the browser, run the command:
- minikube service webapp-svc -n webapp



WRITTEN QUESTIONS ANSWERS:
1. A StatefulSet is specifically designed for stateful applications like databases like PostgreSQL, where unique identity, ordered deployment, and stable persistent storage are critical. Using a standard Deployment for a database would cause severe architectural issues:

- Data corruption: A Deployment cannot dynamically provision a seperate unique PVC for each replica. Meaning if we were to scale our application and add more replicas, they would be all fighting for the same memory, leading to race conditions and corrupting the data since postgres isnt built to handle multiple concurrent instances of writing.

- Lock during updates: PostgreSQL uses ReadWriteOnce access mode, meaning that once a pod is attached to it, a new one cannot attach until the owner is releasing it. And in the case of a rolling update, where we first create new pods and then terminate the old one, we will got into a Lock preventing from us to continue.

- Loss of network identifiers: Pods in deployment reciece random names, if a pod crashes and restarts both of its name and adrress will be different. since we cant predict what they will be, it can mean other pods cant commuinicate with it, breaking the application.

2. A configMap is used to store non sensitive enviorment variables like names and ports in plain text, and a secret is used to store sensitive variables like usernames and password that with extra layers of protection like encoding to base64 and encryption. The seperation between the two is to prevent leaks of sensitive information. 
- Configmaps values are stored as a plain text, meaing anyone withing the cluster with basic access. 

- In addition, seperating the two can allow the administrators to ensure only authorized pods, like backend, can access this information, further increasing security against leaks.

3. The errors happen because new pods start running but aren't actually ready to process requests yet (like waiting to connect to the database). To fix this, we use a RollingUpdate strategy with three settings:

- readinessProbe: Tells Kubernetes to check if the app is actually ready (not just alive) before sending users to it.

- maxUnavailable: 0: Forces Kubernetes to keep all old pods running until the new ones pass their readiness checks, ensuring zero downtime.

- maxSurge: Sets a limit on how many extra, temporary pods can be created during the update so we don't overload the cluster's hardware.

4. The webapp pod is asking the internal DNS server of the cluster what ip corresponds to the name "postgres-svc", and in return it gets the internal ip of the service. The pod is then sending the data using this internal ip and port, and it is recevied by the kubeproxy. the kubeproxy sees that the postgres-svc service is an internal pipe to the postgres pod, and routes the data to the pod. the pod is listening on the port 5432 and recives that data. 

5. first we will have to diagnose the root cause for this reperated crash and creation loop. 
we will run the command: 
kubectl describe pod <pod-name> -n <namespace-name>

This command will let us check out if the reason for the crash is system related, such as error in pulling image, syntax errors in the yaml file like error pulling variables, or resource limit being hit.

If the infrastructure is healthy but the pod keeps restarting (usually indicated by an Exit Code: 1 in the previous step), the issue is inside the application code.

For that we would use the command:

kubectl logs <pod-name> --previous -n <namespace-name>

Since standard logs only show the current running container, adding the --previous flag is critical—it lets us read the stdout/stderr of the dead container right before it crashed, exposing things like database connection failures or unhandled code exceptions.
