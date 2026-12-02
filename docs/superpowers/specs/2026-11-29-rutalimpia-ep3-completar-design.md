# Diseño: completar RutaLimpia según observaciones y pauta EP3

Fecha: 2026-11-29

## Intención

Cerrar las observaciones del docente aplicando cambios reales al repositorio (no redactando los comentarios) y completar los indicadores de la pauta EP3 que hoy faltan. La meta es que cualquier persona pueda clonar, levantar y desplegar el sistema desde cero, y que el control de versiones siga una estrategia explícita.

## Objetivos

1. **Reproducibilidad local (G1).** Reemplazar el placeholder `git clone <URL_DEL_REPOSITORIO>` por `git clone https://github.com/criatop/RutaLimpia.git` en los 6 README de servicio. Agregar un README raíz con prerequisites, orden recomendado de arranque (MySQL → eureka-server → ms-auth/ms-flota/ms-rutas/ms-solicitudes → api-gateway), comandos `.bat` existentes y verificación (Eureka, Swagger, endpoints, Postman).
2. **Control de versiones (G2).** Estrategia: `main` (estable), `develop` (integración), `feature/*`, `hotfix/*`. Documentarla en `docs/estrategia-de-ramas.md` y enlazarla desde el README raíz. Crear la rama `develop` y una rama de trabajo `feature/documentacion-ep3` sobre el estado actual.
3. **CI/CD (G3, IE4/IE5/IE6).** `.github/workflows/ci.yml` con jobs: `build-test` (matriz Maven de los 6 servicios, Java 17), `docker` (build y push a GHCR), `provision` (Terraform AWS: `fmt`/`validate`/`plan`, `apply` con aprobación manual), `deploy` (SSH al manager de Swarm, `docker stack deploy`), `e2e` (Newman sobre la colección Postman contra el gateway).
4. **Swarm (G4, IE3/IE7/IE8/IE9).** `docker-stack.yml` separado de `docker-compose.yml`: imágenes publicadas (sin `build:` ni `container_name`), `deploy.replicas`, `placement.constraints` para manager/worker, healthchecks y red overlay. Scripts `scripts/swarm-init.sh` (init manager, unir workers) y `scripts/escalar.sh` (`docker service scale`). README con decisión técnica: compose para local, stack para cluster.
5. **Serverless + cola (G5, IE10/IE11/IE13/IE14).** Función AWS Lambda en Python (`lambda/asignaciones/` ) disparada por SQS; productor SQS opcional en `ms-solicitudes` activado por variable de entorno (sin romper el publisher local actual); plantilla SAM/Terraform para crear cola, Lambda, permisos y DLQ.
6. **E2E (G6, IE15).** Ejecución de `RutaLimpia.postman_collection.json` con Newman en el pipeline y documentación del comando local.

## No objetivos

- IE16/IE17 (video y audio de la presentación): son artefactos de exposición, no del repositorio.
- Cambiar lógica de negocio, versiones de Spring Boot (3.3.5) ni el `docker-compose.yml` local que ya funciona.
- Subir credenciales o URLs de ambientes reales: todo va por GitHub Secrets / variables.

## Restricciones y hallazgos

- Proyecto: Java 17, Spring Boot 3.3.5, Spring Cloud, MySQL 8, 6 servicios con Dockerfile y tests H2.
- `docker-compose.yml` actual usa `container_name` y `build:` → no es desplegable tal cual en Swarm; por eso se crea un stack file separado.
- Las variables `SERVICIOS_FLOTA_URL`/`SERVICIOS_RUTAS_URL` del compose no coinciden con `FLOTA_URL`/`RUTAS_URL` de `application.properties`: se alinean en el stack y se documenta.
- Worktree actual en HEAD desposeído (`detached HEAD`); las ramas se crean sin cambiar el contenido de los archivos de trabajo.

## Enfoques considerados

- **A (elegido): alcance completo.** Docs + ramas + CI/CD + Swarm + FaaS/cola + E2E. Cubre todas las observaciones y la pauta; es el más extenso.
- **B: solo docs + ramas.** Cierra las observaciones directas, deja IE4/5/7/10/11/13 sin evidencia.
- **C: docs + ramas + CI/Swarm, diferir FaaS/cola.** Intermedio; deja dos indicadores de la pauta sin cubrir.

Se eligió A porque el usuario pidió explícitamente completar lo que falta de la pauta EP3 además de las correcciones.

## Decisiones tomadas por el implementador (no acordadas explícitamente)

- Estrategia de ramas: `main` / `develop` / `feature/*` / `hotfix/*` (el PDF no define cuál se pidió).
- Proveedor cloud: AWS (SQS + Lambda + EC2 para el Swarm),región `us-east-1` por defecto, con Terraform en `infra/`.
- Registro de imágenes: GitHub Container Registry (GHCR).
- Sin credenciales en el repo: GitHub Secrets (`AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, `SWARM_SSH_KEY`, `SWARM_HOST`).

## Decisiones cerradas con el usuario

- **Ramas:** crear `develop` desde `main` y `feature/documentacion-ep3` desde `develop`. Los cambios quedan en el árbol de trabajo **sin commits**. No se hace push.
- **Nube:** existe cuenta AWS y los artefactos se aprovisionan realmente. El `terraform apply` y el deploy en Swarm requieren credenciales y confirmación explícita del usuario en el momento de ejecutarlos; el pipeline deja `apply` detrás de aprobación manual.

## Contratos y detalles cerrados por el implementador

Estas decisiones son mías, no acordadas explícitamente; se pueden corregir al revisar el diseño.

- **Estado Git inicial:** las ramas se crean desde el commit actual `d43f32e` (el worktree está en `detached HEAD`, equivalente a `main`). `ep3_extract.txt` es un helper temporal de análisis y se elimina; el directorio `docs/` (con este diseño) se conserva.
- **Orden de creación de artefactos:** README raíz → 6 README de servicio → `docs/estrategia-de-ramas.md` → `docker-stack.yml` y `scripts/` → `infra/` y `lambda/` → `.github/workflows/ci.yml`. Las ramas se crean antes de tocar archivos.
- **Contrato SQS:** mensaje JSON `{"solicitudId": <String>, "estado": <String>, "timestamp": <ISO-8601>}`. `solicitudId` es el `folio` que ya entrega `AsignacionPublisher.publicar(String folio)`. La Lambda valida el payload y, si está configurada `SOLICITUDES_URL`, hace `POST` interno; si no, solo registra el evento. No duplica reglas de negocio.
- **Publisher en `ms-solicitudes`:** se mantiene `LocalAsignacionPublisher` y se agrega un `SqsAsignacionPublisher` seleccionado por `PUBLISHER_MODE=sqs`; por defecto sigue siendo `local`. Requiere `AWS_REGION` y `SQS_QUEUE_URL`.
- **Servicios del stack:** `mysql-db`, `eureka-server`, `api-gateway`, `ms-auth`, `ms-flota`, `ms-rutas`, `ms-solicitudes` en red overlay `rutalimpia-network`. MySQL con volumen y `placement` en manager; `eureka-server` y `api-gateway` con 2 réplicas y healthchecks; microservicios con 2 réplicas.
- **Alineación de variables:** en el stack se usan `FLOTA_URL`/`RUTAS_URL` y `EUREKA_URL`, coherentes con `application.properties`. El `docker-compose.yml` local no se modifica; se documenta la diferencia en el README raíz.
- **CI:** un único workflow `.github/workflows/ci.yml` con `push`/`pull_request` a `main` y `develop`, más `workflow_dispatch`. Matriz Maven de los 6 servicios en un solo job. Imágenes etiquetadas con el SHA en GHCR. `apply` y `deploy` tras `environment: production` (aprobación manual). `e2e` usa `newman run RutaLimpia.postman_collection.json --env-var gateway=<URL del gateway>` (la colección define la variable `gateway`, no `baseUrl`) y falla si Newman devuelve errores.
- **Terraform:** `infra/` con backend S3 opcional (por defecto local), `variables.tf` para `region` (default `us-east-1`), cola SQS + DLQ, Lambda, rol IAM mínimo e instancias EC2 para manager/workers. Los secretos van en GitHub Secrets (`AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, `SWARM_HOST`, `SWARM_SSH_KEY`).
- **Scripts:** `scripts/swarm-init.sh` hace `docker swarm init` en manager e imprime el comando `join` para workers; `scripts/escalar.sh <servicio> <réplicas>` usa `docker service scale`. Los `.bat` existentes siguen siendo la vía recomendada en local y no se reescriben.

## Lo que queda al builder

- Ejecutar el plan derivado (skills `writing-plans`), sin inventar indicadores nuevos.
- No hacer commits ni push: dejar todos los cambios en el árbol de trabajo sobre `feature/documentacion-ep3`.
- Pedir confirmación y credenciales antes de cualquier `terraform apply` o deploy real.
