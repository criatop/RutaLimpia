# RutaLimpia

Sistema de gestión de rutas de recolección construido con microservicios Spring Boot.

## Requisitos

- Java 17
- Maven 3.9+
- Docker y Docker Compose
- Node.js y Newman (para las pruebas E2E)

## Clonar

```bash
git clone https://github.com/criatop/RutaLimpia.git
cd RutaLimpia
```

## Orden de arranque recomendado

1. `mysql-db` (base de datos)
2. `eureka-server` (registro de servicios)
3. `ms-auth`, `ms-flota`, `ms-rutas`, `ms-solicitudes` (microservicios)
4. `api-gateway` (punto de entrada)

En Windows se puede usar `iniciar.bat` y `detener.bat`. Para levantar todo con Docker Compose:

```bash
docker compose up -d --build
```

## Verificación

- Eureka: http://localhost:8761
- Swagger de cada servicio: `http://localhost:<puerto>/swagger-ui.html`
- Gateway: http://localhost:8080

## Pruebas E2E

```bash
newman run RutaLimpia.postman_collection.json --env-var gateway=http://localhost:8080
```

## Swarm y AWS

`docker-compose.yml` es para ejecución local. `docker-stack.yml` es el stack para Docker Swarm. Los scripts de `scripts/` y la infraestructura de `infra/` permiten desplegar en AWS. La estrategia de ramas está en `docs/estrategia-de-ramas.md`.

### AWS Academy Learner Lab

El lab entrega credenciales temporales, así que no se crea un usuario IAM propio:

1. Iniciar el lab y copiar `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY` y `AWS_SESSION_TOKEN` desde **AWS Details → AWS CLI**.
2. Crear un key pair `rutalimpia-key` en EC2 (`us-east-1`) y guardar el `.pem`.
3. Configurar los secrets del repo: `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, `AWS_SESSION_TOKEN`, `SWARM_HOST`, `SWARM_SSH_KEY` y `GATEWAY_URL`.
4. Crear el Environment `production` con aprobador; los jobs `provision` y `deploy` esperan esa aprobación.
5. Primera ejecución: `Run workflow`, revisar el `terraform plan` y aprobar. Copiar el output `manager_public_ip` a `SWARM_HOST` y a `GATEWAY_URL` (`http://<IP>:8080`).
6. Segunda ejecución: workflow completo. `provision` publica `queue_url` y `deploy` la inyecta como `SQS_QUEUE_URL` en el stack.

Notas: el tipo de instancia por defecto es `t3.micro` para no exceder la cuota de vCPU del lab, y el puerto 8080 está abierto al público para que Newman pueda correr desde GitHub Actions. Las credenciales caducan al detener el lab; hay que repetir el paso 1 y actualizar los secrets en cada sesión.
