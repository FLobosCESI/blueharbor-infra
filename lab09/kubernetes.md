# Lab 09 — Exercise 9.4: orquestar TrackIt en Kubernetes

## 9.4.1 Entorno

kubectl v1.38.0 y minikube v1.39.0 instalados desde los binarios oficiales, sin snap.
Clúster: `minikube start --driver=docker --cpus 2 --memory 2500`, Kubernetes v1.37.0.
Nodo `minikube` en estado Ready.

## 9.4.2 Manifiesto k8s/trackit.yaml

Deployment `trackit` con 3 réplicas y estrategia RollingUpdate `maxUnavailable: 1` / `maxSurge: 1`.
Imagen `ghcr.io/floboscesi/trackit:latest` con `imagePullPolicy: Always`, `APP_VERSION=1.2.0`.
readinessProbe y livenessProbe sobre `/health:8000`, con `initialDelaySeconds` 3 y 10.
requests 50m / 64Mi, limits 250m / 128Mi.
Service `trackit` de tipo NodePort, `port: 80` hacia `targetPort: 8000`.
Validación previa con `kubectl apply --dry-run=client`: deployment y service creados en dry run.

## 9.4.3 Despliegue y servicio

Tres pods `1/1 Running` en el nodo minikube, IPs 10.244.0.3, 10.244.0.4 y 10.244.0.5.
URL del servicio: http://192.168.49.2:30168
Seis peticiones consecutivas devolvieron tres pods distintos:
p4qwp, mt6w2, jvrbn, p4qwp, p4qwp, mt6w2.

## 9.4.4 Self-healing

Pod borrado: trackit-64856fd9bf-p4qwp
El Deployment creó el reemplazo trackit-64856fd9bf-67wdg, que alcanzó 1/1 Running en 9s
mientras jvrbn y mt6w2 siguieron sirviendo con 3m21s de antigüedad.
`kubectl get deployment trackit` mantuvo 3/3 en READY durante todo el proceso.

## 9.4.5 Escalado

`kubectl scale deployment/trackit --replicas=5`: cinco pods 1/1 Running, con 49ffs y 6dgdf nuevos.
`kubectl scale deployment/trackit --replicas=3`: vuelta a 67wdg, jvrbn y mt6w2, Deployment en 3/3.

## 9.4.6 Rolling update y rollback

`kubectl set env deployment/trackit APP_VERSION=1.3.0` y `rollout status`: successfully rolled out.
La respuesta pasó a `version 1.3.0 served by trackit-6b96d5bf6d-nv6tt`.
`kubectl rollout history` mostró las revisiones 1 y 2.
`kubectl rollout undo` devolvió `version 1.2.0` con pods del hash 64856fd9bf y el Deployment en 3/3.

## 9.4.7 Release fallido

`kubectl set image deployment/trackit trackit=ghcr.io/floboscesi/trackit:nope`.
Los pods nuevos 7pl74 y tfvxx quedaron en 0/1 alternando ErrImagePull e ImagePullBackOff,
mientras h7p99 y ml58q siguieron 1/1 Running sirviendo la versión 1.2.0.
`kubectl rollout undo` restauró tres pods 1/1 Running (h2l26, h7p99, ml58q) y la respuesta
volvió a `version 1.2.0 served by trackit-64856fd9bf-h7p99`.

## 9.4.8 Qué protege cada probe y cada límite

La readinessProbe protege al Service: mientras `/health:8000` no responda 200, el pod queda fuera de los endpoints y no recibe tráfico, así que un arranque lento o una dependencia caída no se traduce en errores para el usuario. Su `initialDelaySeconds: 3` da margen al proceso para enlazar el puerto antes del primer sondeo.

La livenessProbe protege la disponibilidad a largo plazo: si el proceso se queda colgado y deja de responder en `/health`, el kubelet reinicia el contenedor en lugar de dejar un pod zombi en los endpoints. Su `initialDelaySeconds: 10` evita que un arranque lento se confunda con un cuelgue y provoque un bucle de reinicios.

Los requests protegen al planificador y a los vecinos: 50m y 64Mi garantizan que el scheduler solo coloque el pod en un nodo con esa capacidad libre, de modo que tres réplicas no se apilen en un nodo ya saturado y el rendimiento no dependa de la suerte del reparto.

Los limits protegen al nodo y al resto de pods: 250m acotan el consumo de CPU para que un pod desbocado no ahogue a sus compañeros, y 128Mi ponen un techo de memoria que evita que un fallo de la aplicación se lleve por delante el nodo entero; al superarlo, el contenedor se reinicia en lugar de arrastrar al clúster.

`maxUnavailable: 1` y `maxSurge: 1` protegen la disponibilidad durante el despliegue: nunca hay menos de dos pods sirviendo ni más de cuatro existiendo a la vez, y por eso el release fallido del 9.4.7 deja la versión anterior en pie mientras el pod nuevo no arranca.
