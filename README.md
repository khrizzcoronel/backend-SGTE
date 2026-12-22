# SGTE — Backend principal

API REST del Sistema de Gestión de Trámites Estudiantiles (SGTE). Gestiona cuentas y autenticación, catálogos académicos, plantillas, flujos de aprobación, solicitudes con documentos y notificaciones para estudiantes, coordinadores y decanos.

## Datos y adjuntos locales

PostgreSQL guarda las solicitudes y su historial en un volumen local de Docker. Azurite guarda los PDF en otro volumen local. Compose descarga y arranca Azurite como contenedor con la configuración incluida. Para el almacenamiento basta con Docker y Compose.

Cada integrante trabaja con sus propias solicitudes y adjuntos en su computadora. Los volúmenes conservan esos datos al detener y volver a levantar el entorno. Para las pruebas, usa las cuentas de demostración y archivos ficticios.

## Primer arranque

Se necesita Git, Docker con Compose en modo de contenedores Linux y acceso a los tres repositorios. Inicia Docker Desktop si lo usas en Windows o macOS. Clona los tres repositorios desde una misma carpeta y ejecuta Compose desde la raíz de `backend-SGTE`. Si ya los tienes en carpetas hermanas, entra en `backend-SGTE` y ejecuta solo el último comando.

```sh
git clone https://github.com/khrizzcoronel/backend-SGTE.git
git clone https://github.com/khrizzcoronel/frontend-SGTE.git
git clone https://github.com/khrizzcoronel/backend-AUX.git
cd backend-SGTE
docker compose up --build -d --wait
```

Si el frontend o el auxiliar están en otra ubicación, copia `.env.example` a `.env` y ajusta `SGTE_FRONTEND_DIR` o `SGTE_AUX_DIR`. En Windows puedes usar rutas como `C:/Users/TuUsuario/proyectos/backend-SGTE`. También puedes ajustar `SGTE_PORT` si el puerto 4200 está ocupado.

Abre [el portal local](http://localhost:4200). El Compose incluye el portal Angular, las dos API Spring Boot, PostgreSQL 17 y Azurite. El puerto del portal se publica solo en `localhost`.

## Cuentas de demostración

Todas usan la contraseña de prueba `SGTE-Demo-2026!`.

| Usuario | Rol y ámbito |
|---|---|
| `estudiante.demo` | Estudiante de Software |
| `estudiante2.demo` | Segundo estudiante de Software |
| `coordinador.demo` | Coordinación de Software |
| `coordinador.tel` | Coordinación de Telemática |
| `coordinador.ti` | Coordinación de Tecnologías de la Información |
| `coordinador.si` | Coordinación de Sistemas de Información |
| `decano.demo` | Decanato de la facultad |

El estudiante puede enviar una **Constancia académica (DEMO)** con un PDF ficticio. Entra luego como `coordinador.demo` para revisar la solicitud y como `decano.demo` para resolverla. El estudiante puede consultar el resultado en Seguimiento.

## Probar el registro con backend-AUX

`backend-AUX` está dockerizado y arranca automáticamente como servicio `backend-aux` con el mismo `docker compose up --build -d --wait`. Durante la inicialización, `db-init` prepara su base `sga-auxiliar01` y carga los perfiles académicos ficticios que usa el portal para validar el registro.

Para probar la validación académica, abre la opción de registro del portal e ingresa la cédula ficticia `DEMO000003`.

## Verificación y uso diario

```sh
docker compose ps -a
docker compose run --rm -T smoke
```

`db-init` debe salir con código `0`. `smoke` verifica la validación auxiliar, el acceso de los tres roles, el envío y la descarga del PDF, la aprobación secuencial, el rechazo y el bloqueo de nuevas decisiones al cerrar. Cada ejecución crea dos solicitudes de prueba.

```sh
docker compose logs db-init backend backend-aux frontend
docker compose down
```

`docker compose down` conserva las bases y los adjuntos. El primer arranque de un entorno con volúmenes vacíos vuelve a aplicar los esquemas y la carga ficticia.

## Cómo está armado

- **Frontend.** Nginx sirve Angular y envía las llamadas del navegador a la API principal y al auxiliar desde el mismo origen. Las dos API y PostgreSQL quedan en la red interna de Docker.
- **PostgreSQL.** Un servicio hospeda `sgte-db01` y `sga-auxiliar01`. `db-init` ejecuta los SQL de cada repositorio y agrega las cuentas de prueba antes de cargar los flujos. Al volver a iniciar con los mismos volúmenes conserva las solicitudes existentes.
- **Azurite.** Usa el SDK Azure Blob del backend y un volumen local. El contenedor de archivos ficticios permite lectura directa de objetos desde el portal. Nginx sirve las descargas en el mismo origen y la configuración de las cuentas de prueba desactiva los canales externos. El proxy bloquea los endpoints de IA, correo y WhatsApp en este entorno.
- **Imágenes.** El Dockerfile principal usa el código de este repositorio. Los Dockerfiles del frontend y del auxiliar usan sus carpetas como contextos de compilación. El build del auxiliar fija el procesador Lombok en la misma versión publicada que usa el backend principal. Las credenciales conocidas y el acceso a adjuntos de esta configuración corresponden exclusivamente al entorno local de demostración.

## Tecnología

Java 25, Spring Boot 3.5, Maven y PostgreSQL.

## Base de datos

La aplicación usa `sgte-db01` en PostgreSQL y valida el esquema al iniciar (`ddl-auto=validate`). Los scripts para crear la base, el esquema y los datos de demostración están en [`database/`](database/README.md). El registro de cuentas utiliza datos académicos consultados por el frontend al backend auxiliar.

## Ejecutar únicamente la API principal sin Compose

1. Crear la base y el esquema siguiendo `database/README.md`.
2. Copiar `src/main/resources/application.example.properties` como `application.properties` y configurar las variables `DB_PASSWORD`, `AZURE_STORAGE_CONNECTION_STRING`, `JWT_SECRET`, `WHATSAPP_API_KEY` y `GROQ_API_KEY`. El archivo local queda excluido de Git.
3. Iniciar la aplicación:

```bash
./mvnw spring-boot:run
```

La API escucha en `http://localhost:8080`. Para enviar correos, configurar las variables de entorno `SMTP_USERNAME`, `SMTP_PASSWORD` y `SMTP_FROM`. El servicio de WhatsApp usa `http://localhost:7075` según `whatsapp.service.url`.

## Rutas principales

- `POST /api/sistema/registro`: registro de cuentas.
- `POST /api/sistema/autenticacion/iniciar-sesion`: inicio de sesión.
- `/api/solicitudes`: creación y seguimiento de trámites.
