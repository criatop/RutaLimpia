# RutaLimpia EP3: completar documentación, ramas, CI/CD, Swarm y FaaS

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Cerrar las observaciones del docente y completar los indicadores EP3 que faltan, dejando el repo reproducible desde cero en local y listo para desplegar en AWS.

**Architecture:** Se mantiene el `docker-compose.yml` local que ya funciona y se agrega un `docker-stack.yml` separado para Swarm. La cola local sigue siendo el default; un publisher SQS opcional y una Lambda procesan el mismo contrato JSON. Un único workflow de GitHub Actions encadena build, imágenes, Terraform y deploy.

**Tech Stack:** Java 17, Spring Boot 3.3.5, Maven, MySQL 8, Docker Swarm, AWS (SQS, Lambda, EC2, IAM), Terraform, GitHub Actions, Python 3.12, Newman.

**Spec:** `docs/superpowers/specs/2026-11-29-rutalimpia-ep3-completar-design.md`

## Global Constraints

- Repositorio real: `https://github.com/criatop/RutaLimpia.git`. No existe otro placeholder permitido.
- Java 17, Spring Boot `3.3.5`, versiones de los poms sin cambios.

- Variables de entorno del stack: `FLOTA_URL`, `RUTAS_URL`, `EUREKA_URL` (coherentes con `application.properties`). El compose local no se modifica.
- Contrato SQS: `{"solicitudId": <String>, "estado": <String>, "timestamp": <ISO-8601>}`.
- Publisher: `PUBLISHER_MODE=local` por defecto; `PUBLISHER_MODE=sqs` activa SQS. `LocalAsignacionPublisher` sigue funcionando igual.
- Colección Postman: variable `gateway` (valor default `http://localhost:8080`); Newman se invoca con `--env-var gateway=<URL>`.
- Ramas: `develop` desde `main`, `feature/documentacion-ep3` desde `develop`. **No se hacen commits ni push.** Todos los cambios quedan en el árbol de trabajo.
- Nube: no ejecutar `terraform apply` ni deploys sin credenciales y confirmación explícita del usuario.
- Sin credenciales en archivos: solo GitHub Secrets (`AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, `SWARM_HOST`, `SWARM_SSH_KEY`).
- Los `.bat` existentes no se reescriben.

## Review Focus

- Placeholder `URL_DEL_REPOSITORIO` olvidado en algún README → la verificación de la tarea 2 busca la cadena en todo el repo y espera 0 coincidencias.
- Orden de arranque ausente o ambiguo → la tarea 1 verifica que el README raíz contenga la secuencia `mysql-db → eureka-server → ms-auth, ms-flota, ms-rutas, ms-solicitudes → api-gateway`.
- Stack no desplegable (`build:`, `container_name`) o variables desalineadas → la tarea 4 verifica con parser YAML que no aparezcan `build`/`container_name` y que las URLs usen `EUREKA_URL`, `FLOTA_URL`, `RUTAS_URL`.
- Cambio accidental del comportamiento local al agregar SQS → la tarea 5 prueba que sin `PUBLISHER_MODE=sqs` se usa `LocalAsignacionPublisher`.
- Payload SQS malformado o inconsistente → la tarea 6 prueba que un registro inválido se marca como fallido y uno válido no, y la tarea 5 verifica el JSON enviado.

---

### Task 1: README raíz y estrategia de ramas

**Files:**
- Create: `README.md`
- Create: `docs/estrategia-de-ramas.md`

**Interfaces:**
- Produces: `README.md` con secciones `Requisitos`, `Clonar`, `Orden de arranque`, `Verificación`, `Ejecución E2E`, `Swarm y AWS`, enlace a `docs/estrategia-de-ramas.md`.
- Produces: `docs/estrategia-de-ramas.md` con `main`, `develop`, `feature/*`, `hotfix/*`, regla de PR y el estado actual de ramas sin commits.

- [ ] **Step 1: Escribir `README.md`**

Contenido obligatorio: prerrequisitos (Java 17, Maven 3.9+, Docker, Docker Compose, Node para Newman); `git clone https://github.com/criatop/RutaLimpia.git`; `cd RutaLimpia`; orden recomendado: `mysql-db`, `eureka-server`, los cuatro microservicios, `api-gateway`; comandos existentes `iniciar.bat` / `detener.bat`; verificación en `http://localhost:8761`, Swagger de cada servicio y el gateway `http://localhost:8080`; comando `newman run RutaLimpia.postman_collection.json --env-var gateway=http://localhost:8080`; nota de que `docker-compose.yml` es local y `docker-stack.yml` es para Swarm; enlace a `docs/estrategia-de-ramas.md`.

- [ ] **Step 2: Escribir `docs/estrategia-de-ramas.md`**

Definir: `main` estable, `develop` integración, `feature/*` y `hotfix/*` desde `develop`, PR de feature a develop y de develop a main, sin push directo a `main`. Registrar que en este trabajo las ramas creadas son `develop` y `feature/documentacion-ep3` desde `d43f32e`, con cambios sin commitear.

- [ ] **Step 3: Verificar**

Run: `Select-String -Path README.md -Pattern 'URL_DEL_REPOSITORIO','mysql-db','eureka-server','api-gateway','gateway'`
Expected: 0 coincidencias de `URL_DEL_REPOSITORIO`; el resto presente. Y `Test-Path docs/estrategia-de-ramas.md` → `True`.

### Task 2: Corregir los seis README de servicio

**Files:**
- Modify: `eureka-server/README.md`, `ms-auth/README.md`, `ms-flota/README.md`, `ms-rutas/README.md`, `ms-solicitudes/README.md`, `api-gateway/README.md`

**Interfaces:**
- Consumes: orden de arranque definido en Task 1.

- [ ] **Step 1: Reemplazar el placeholder en los seis archivos**

En cada uno, sustituir exactamente `git clone <URL_DEL_REPOSITORIO>` por `git clone https://github.com/criatop/RutaLimpia.git`. Mantener el resto del README (endpoints, Swagger, structure) sin cambios. Agregar una línea `Clonar desde la raíz del repo; para ejecutar este servicio, entrar con cd <nombre-del-servicio>.` y una línea apuntando al orden de arranque del README raíz.

- [ ] **Step 2: Verificar**

Run: `Select-String -Path *\README.md -Pattern 'URL_DEL_REPOSITORIO'`
Expected: 0 coincidencias. Y `Select-String -Path README.md,ms-*\README.md,eureka-server\README.md,api-gateway\README.md -Pattern 'criatop/RutaLimpia.git'` → una coincidencia por archivo.

- [ ] **Step 3: Eliminar el helper temporal**

Run: `Remove-Item ep3_extract.txt`
Expected: el archivo ya no existe y `git status --short` solo muestra `docs/`, `README.md`, `docker-stack.yml`, `scripts/`, `infra/`, `lambda/`, `.github/` y los README modificados.

### Task 3: Stack de Swarm y scripts

**Files:**
- Create: `docker-stack.yml`
- Create: `scripts/swarm-init.sh`
- Create: `scripts/escalar.sh`

**Interfaces:**
- Consumes: imágenes `ghcr.io/criatop/rutalimpia-<servicio>:<tag>`; variables de Task 1.
- Produces: servicios `rutalimpia_mysql-db`, `rutalimpia_eureka-server`, etc., en la red overlay `rutalimpia-network`.

- [ ] **Step 1: Escribir `docker-stack.yml`**

Siete servicios (`mysql-db`, `eureka-server`, `api-gateway`, `ms-auth`, `ms-flota`, `ms-rutas`, `ms-solicitudes`). Sin `build:` ni `container_name`. Imagen `ghcr.io/criatop/rutalimpia-<servicio>:${IMAGE_TAG:-latest}`; MySQL usa `mysql:8.0`. Red overlay `rutalimpia-network`. MySQL: volumen `mysql_data`, `MYSQL_ROOT_PASSWORD: root`, healthcheck `mysqladmin ping`, `deploy.placement.constraints: [node.role == manager]`. `eureka-server` y `api-gateway`: `deploy.replicas: 2`, healthcheck con `wget`. Los cuatro microservicios: `deploy.replicas: 2`, `SPRING_DATASOURCE_*` con la BD correspondiente, `EUREKA_URL: http://eureka-server:8761/eureka`. `ms-solicitudes` además `FLOTA_URL: http://ms-flota`, `RUTAS_URL: http://ms-rutas`, `PUBLISHER_MODE: sqs` y `SQS_QUEUE_URL`/`AWS_REGION` desde entorno. Usar `deploy.update_config` y `deploy.restart_policy`.

- [ ] **Step 2: Escribir `scripts/swarm-init.sh`**

Script bash con `set -euo pipefail` que lee `SWARM_ADVERTISE_ADDR` (obligatorio), ejecuta `docker swarm init --advertise-addr "$SWARM_ADVERTISE_ADDR"` e imprime `docker swarm join-token worker`.

- [ ] **Step 3: Escribir `scripts/escalar.sh`**

`scripts/escalar.sh <servicio> <réplicas>` valida dos argumentos y que `<réplicas>` sea entero positivo, luego ejecuta `docker service scale "rutalimpia_${servicio}=${replicas}"`.

- [ ] **Step 4: Verificar estáticamente**

Run (Python, sin depender de Docker): cargar YAML con `yaml.safe_load` y comprobar que `set(['build','container_name'])` no aparece en ningún servicio, que hay 7 servicios y que las variables incluyen `EUREKA_URL`, `FLOTA_URL`, `RUTAS_URL`.
Expected: `OK 7 servicios sin build/container_name, variables alineadas`. Y `bash -n scripts/swarm-init.sh scripts/escalar.sh` → sin salida.

### Task 4: Publisher SQS en `ms-solicitudes`

**Files:**
- Modify: `ms-solicitudes/pom.xml`
- Modify: `ms-solicitudes/src/main/resources/application.properties`
- Modify: `ms-solicitudes/src/main/java/com/rutalimpia/solicitudes/messaging/LocalAsignacionPublisher.java`
- Create: `ms-solicitudes/src/main/java/com/rutalimpia/solicitudes/messaging/SqsAsignacionPublisher.java`
- Test: `ms-solicitudes/src/test/java/com/rutalimpia/solicitudes/messaging/SqsAsignacionPublisherTest.java`

**Interfaces:**
- Consumes: `AsignacionPublisher.publicar(String folio)` (existente).
- Produces: bean `SqsAsignacionPublisher` condicionado a `rutalimpia.publisher.mode=sqs`; JSON `{solicitudId, estado, timestamp}`.

- [ ] **Step 1: Escribir el test que falla**

`SqsAsignacionPublisherTest`: con un `SqsClient` mock, `publisher.publicar("F-123")` debe invocar `sendMessage` una vez; capturar `SendMessageRequest` y afirmar `queueUrl() == "http://cola"` y que `messageBody()` parseado contiene `solicitudId == "F-123"`, `estado == "PENDIENTE"` y `timestamp` parseable como ISO-8601. Segundo test: con `LocalAsignacionPublisher`, `publicar` no lanza y no usa `SqsClient`.

- [ ] **Step 2: Ejecutar el test y verificar que falla**

Run: `mvn -f ms-solicitudes/pom.xml -Dtest=SqsAsignacionPublisherTest test`
Expected: FAIL por `SqsAsignacionPublisher` no existe.

- [ ] **Step 3: Agregar dependencia y propiedades**

En `pom.xml`, importar BOM `software.amazon.awssdk:bom:2.25.60` en `dependencyManagement` y agregar `software.amazon.awssdk:sqs`. En `application.properties` agregar:
`rutalimpia.publisher.mode=${PUBLISHER_MODE:local}`, `rutalimpia.sqs.queue-url=${SQS_QUEUE_URL:}`, `aws.region=${AWS_REGION:us-east-1}`.

- [ ] **Step 4: Implementar los beans**

`SqsAsignacionPublisher` implementa `AsignacionPublisher`, recibe `SqsClient` y `rutalimpia.sqs.queue-url` por constructor; serializa el JSON con Jackson `ObjectMapper` y llama `sqsClient.sendMessage(...)`. Anotarlo `@Component` y `@ConditionalOnProperty(name="rutalimpia.publisher.mode", havingValue="sqs")`. En `LocalAsignacionPublisher` agregar `@ConditionalOnProperty(name="rutalimpia.publisher.mode", havingValue="local", matchIfMissing=true)` sin cambiar el cuerpo de `publicar`. Registrar `SqsClient` con `@Bean @ConditionalOnProperty(...sqs...)` en una clase `SqsConfig` usando `SqsClient.builder().region(Region.of(...)).build()`.

- [ ] **Step 5: Ejecutar el test y verificar que pasa**

Run: `mvn -f ms-solicitudes/pom.xml -Dtest=SqsAsignacionPublisherTest test`
Expected: PASS (2 tests).

- [ ] **Step 6: Verificar que los tests del servicio siguen verdes**

Run: `mvn -f ms-solicitudes/pom.xml test`
Expected: BUILD SUCCESS.

### Task 5: Lambda de procesamiento

**Files:**
- Create: `lambda/asignaciones/handler.py`
- Create: `lambda/asignaciones/requirements.txt` (vacío o con comentario; usa solo stdlib)
- Test: `lambda/asignaciones/test_handler.py`

**Interfaces:**
- Consumes: contrato SQS de Task 4.
- Produces: `lambda_handler(event, context)` con respuesta `{"batchItemFailures": [{"itemIdentifier": ...}]}`.

- [ ] **Step 1: Escribir el test que falla**

`test_handler.py`: un evento con un registro válido (`body` JSON con `solicitudId`, `estado`, `timestamp`) y otro con `body` `"{malformed"`. Afirmar que `batchItemFailures` contiene solo el `messageId` del registro inválido. Segundo test: si `SOLICITUDES_URL` está definida, se intenta un `POST` con el payload; si no, no hay request. Usar `unittest.mock.patch` sobre `urllib.request.urlopen`.

- [ ] **Step 2: Ejecutar y verificar que falla**

Run: `python -m pytest lambda/asignaciones/test_handler.py -q`
Expected: FAIL por módulo `handler` inexistente.

- [ ] **Step 3: Implementar `lambda_handler`**

Leer `event["Records"]`, para cada registro hacer `json.loads(r["body"])`, validar que `solicitudId` y `estado` sean strings no vacíos y que `timestamp` sea ISO-8601 con `datetime.fromisoformat`. Los inválidos se agregan a `batchItemFailures`. Si `os.environ.get("SOLICITUDES_URL")` existe, hacer `POST` del payload con `urllib.request` y timeout de 5s; si falla el POST, marcar el registro como fallido. Sin duplicar reglas de negocio.

- [ ] **Step 4: Ejecutar y verificar que pasa**

Run: `python -m pytest lambda/asignaciones/test_handler.py -q`
Expected: 2 passed.

### Task 6: Infraestructura Terraform

**Files:**
- Create: `infra/versions.tf`, `infra/variables.tf`, `infra/main.tf`, `infra/outputs.tf`

**Interfaces:**
- Consumes: `lambda/asignaciones/` de Task 5.
- Produces: outputs `queue_url`, `lambda_function_name`, `manager_public_ip`, `worker_public_ips`.

- [ ] **Step 1: Escribir `versions.tf` y `variables.tf`**

`required_version >= 1.5.0`; providers `hashicorp/aws ~> 5.0`, `hashicorp/archive ~> 2.4`. Variables: `region` (default `us-east-1`), `project_name` (default `rutalimpia`), `instance_type` (default `t3.medium`), `manager_count` (default 1), `worker_count` (default 2), `key_name` (default `""`), `swarm_advertise_addr` (default `""`).

- [ ] **Step 2: Escribir `main.tf`**

Provider AWS con `region = var.region`. Cola `aws_sqs_queue.asignaciones` con `visibility_timeout_seconds = 30` y redrive a `aws_sqs_queue.asignaciones_dlq` (`max_receive_count = 3`). `data "archive_file" "lambda_zip"` sobre `../lambda/asignaciones`. `aws_lambda_function.asignaciones` con `runtime = "python3.12"`, `handler = "handler.lambda_handler"`, `filename = data.archive_file.lambda_zip.output_path`, `role` del IAM creado. `aws_lambda_permission` para SQS. Rol IAM con política mínima: logs y `sqs:ReceiveMessage`/`DeleteMessage`/`GetQueueAttributes`. Security group con reglas para 22, 2377, 7946/tcp+udp, 4789/tcp+udp, 8080 y 8761. Instancias EC2 manager y workers con `count`, `user_data` que instala Docker e imprime el comando de join. Sin `terraform apply` en esta tarea.

- [ ] **Step 3: Escribir `outputs.tf`**

Outputs: `queue_url`, `lambda_function_name`, `manager_public_ip`, `worker_public_ips`.

- [ ] **Step 4: Verificar formato y sintaxis**

Run: `terraform -chdir=infra fmt -check && terraform -chdir=infra init -backend=false && terraform -chdir=infra validate`
Expected: sin diff de formato y `Success!`. Si Terraform no está instalado, documentar el comando en el README y marcar la verificación como pendiente (no instalar dependencias sin permiso).

### Task 7: Pipeline CI/CD

**Files:**
- Create: `.github/workflows/ci.yml`

**Interfaces:**
- Consumes: imágenes GHCR, Terraform de Task 6, stack de Task 3, colección Postman.

- [ ] **Step 1: Escribir el workflow**

`on: push` y `pull_request` a `main`/`develop`, más `workflow_dispatch`. Jobs:
`build-test`: matriz `service: [eureka-server, ms-auth, ms-flota, ms-rutas, ms-solicitudes, api-gateway]`, `setup-java` 17 con caché Maven, `mvn -f ${{ matrix.service }}/pom.xml -B test`.
`docker`: `needs: build-test`, login a GHCR con `${{ secrets.GITHUB_TOKEN }}`, build/push de los seis servicios con tag `${{ github.sha }}`.
`provision`: `needs: docker`, `environment: production`, `aws-actions/configure-aws-credentials` con `AWS_ACCESS_KEY_ID`/`AWS_SECRET_ACCESS_KEY`, `hashicorp/setup-terraform`, `terraform fmt -check`, `init`, `validate`, `plan -out=tfplan`, `apply -auto-approve tfplan` (tras aprobación de environment).
`deploy`: `needs: provision`, `environment: production`, SSH con `SWARM_HOST`/`SWARM_SSH_KEY`, copiar `docker-stack.yml`, exportar `IMAGE_TAG=${{ github.sha }}` y ejecutar `docker stack deploy -c docker-stack.yml rutalimpia`.
`e2e`: `needs: deploy`, instalar Newman, `newman run RutaLimpia.postman_collection.json --env-var gateway=${{ secrets.GATEWAY_URL }}`.

- [ ] **Step 2: Verificar el YAML**

Run (Python): `yaml.safe_load` del archivo y comprobar que existen los cinco jobs y que `provision.environment == 'production'`.
Expected: `OK jobs: build-test, docker, provision, deploy, e2e`.

### Task 8: Verificación final del conjunto

**Files:** ninguno (solo lectura).

- [ ] **Step 1: Chequeo de cobertura de la pauta**

Run: buscar en el árbol de trabajo los artefactos `README.md`, `docs/estrategia-de-ramas.md`, `docker-stack.yml`, `scripts/swarm-init.sh`, `scripts/escalar.sh`, `infra/main.tf`, `lambda/asignaciones/handler.py`, `.github/workflows/ci.yml`, `ms-solicitudes/.../SqsAsignacionPublisher.java`.
Expected: los 9 existen.

- [ ] **Step 2: Chequeo de ramas y ausencia de commits**

Run: `git status --short --branch` y `git log --oneline develop..feature/documentacion-ep3`
Expected: rama actual `feature/documentacion-ep3`, sin commits nuevos (salida vacía en el segundo comando).

- [ ] **Step 3: Entregar la guía de AWS al usuario**

Resumir los pasos manuales pendientes: configurar los cuatro GitHub Secrets más `GATEWAY_URL`, revisar el `terraform plan`, aprobar el environment `production`, ejecutar el workflow y comprobar los outputs. **No ejecutar `terraform apply` ni deploy sin confirmación.**
