# Guía · Configurar y usar GitHub Codespaces

Paso a paso para crear, usar y cuidar tu entorno del curso en GitHub Codespaces: un computador en la nube, ya preparado con Python, Docker, Terraform, minikube y kubectl, que abres desde el navegador.

## 1. Qué es Codespaces y por qué lo usamos

**GitHub Codespaces** es un computador en la nube que GitHub te presta, ya preparado para el curso. Lo abres desde el navegador y ves un editor igual a VS Code, con terminal, archivos y Git. No instalas nada en tu equipo.

**¿Por qué nos sirve?**

- **Todos con el mismo entorno.** El repositorio trae una receta (`.devcontainer/devcontainer.json`) que instala Python 3.12, Docker, Terraform, minikube y kubectl. Si funciona en el codespace de uno, funciona en el de todos.
- **Sirve con cualquier equipo.** Un portátil lento, un computador de la oficina sin permisos de administrador o Windows sin WSL 2: si abre un navegador, abre un codespace.
- **Plan B en clase.** Si Docker Desktop falla en tu equipo, no pierdes la sesión: abres el codespace y sigues con el grupo.

**¿Cuándo NO lo necesitas?** Si ya tienes Docker y Terraform funcionando en tu computador, sigue ahí. Codespaces es una opción, no una obligación.

![Del repo del curso a tu codespace](img-codespaces/flujo.png)

### Cuánto cuesta: la cuota gratuita

Con una cuenta personal gratuita de GitHub tienes cada mes **120 horas-núcleo de cómputo y 15 GB-mes de almacenamiento** sin pagar. Con GitHub Pro (gratis para estudiantes con GitHub Education) son 180 horas-núcleo y 20 GB-mes.

Una *hora-núcleo* es una hora de uso de un núcleo de procesador. Una máquina de 2 núcleos gasta 2 horas-núcleo por cada hora encendida: **120 ÷ 2 = 60 horas reales al mes.** Para el curso, eso alcanza de sobra si eliges la máquina de 2 núcleos y la detienes al terminar.

![Cuántas horas me alcanzan](img-codespaces/horas.png)

**Importante:**

- Si la cuota se acaba, GitHub **no te cobra sin permiso**: los codespaces dejan de funcionar hasta el mes siguiente, salvo que tú configures un método de pago y un límite de gasto. No lo hagas para este curso.
- Las horas solo corren con el codespace **encendido**. El almacenamiento se cuenta **mientras el codespace exista**, aunque esté detenido.
- Puedes ver tu consumo en GitHub: foto de perfil → **Settings** → sección de facturación (**Billing**) → uso de Codespaces.
## 2. Antes de empezar

- [ ] Una **cuenta de GitHub** con correo verificado. Si no la tienes: github.com → **Sign up**.
- [ ] Un navegador actualizado: Chrome, Edge o Firefox.
- [ ] Conexión estable a internet: todo corre en la nube; si se cae la conexión, el editor se desconecta (tus archivos no se pierden).
- [ ] Opcional, si eres estudiante: solicita **GitHub Education** para tener Pro gratis y más horas.

## 3. Paso 1 · Haz tu fork del repositorio del curso

Un **fork** es tu copia personal del repositorio del curso, en tu cuenta. Ahí puedes cambiar, hacer commits y push sin afectar a nadie.

1. Abre **github.com/dlemusg/Estud-IA-Nube-Int**.
2. Arriba a la derecha, clic en **Fork** → **Create fork**. Deja el nombre igual.
3. Quedas en **github.com/tu-usuario/Estud-IA-Nube-Int**. Revisa que arriba diga *forked from dlemusg/Estud-IA-Nube-Int*.

**¿Por qué fork y no abrir el codespace directo en el repo del curso?** Porque en el repo del profesor no tienes permiso de escritura: no podrías hacer `git push` de tu trabajo ni ver tus propios pipelines.

**Activa los pipelines en tu fork.** GitHub apaga GitHub Actions en los forks por seguridad. En tu fork: pestaña **Actions** → botón verde **I understand my workflows, go ahead and enable them**. Sin esto, los workflows de las clases 4 y 5 no correrán en tu copia.

## 4. Paso 2 · Crea tu codespace

1. En **tu fork**, clic en el botón verde **Code**.
2. Pestaña **Codespaces**.
3. Para elegir la máquina, clic en **…** → **New with options…**:
   - **Branch:** `main`
   - **Dev container configuration:** *Estud-IA · Nube Intermedio*
   - **Region:** la que proponga (la más cercana)
   - **Machine type:** **2-core**. Es suficiente y rinde el doble de horas.
4. Clic en **Create codespace**.

La primera vez tarda **3 a 5 minutos**: GitHub arma el contenedor con Python, Docker, Terraform y minikube. Verás un registro de creación; no cierres la pestaña. Las siguientes veces abre en segundos.

**Atajo:** el botón **Create codespace on main** crea uno con las opciones por defecto (normalmente 2 núcleos). Úsalo si no quieres elegir nada.

## 5. Paso 3 · Conoce la pantalla

![Mapa de la pantalla del codespace](img-codespaces/interfaz.png)

- **Terminal:** si no aparece, menú **☰** → **Terminal** → **New Terminal** (o `Ctrl + ñ` / `` Ctrl + ` ``).
- La terminal arranca en `/workspaces/Estud-IA-Nube-Int`, la raíz de tu fork.
- **Guardar:** el editor guarda solo (autosave). Guardar no es lo mismo que subir: para que el cambio llegue a GitHub necesitas commit y push (sección 9).

## 6. Paso 4 · Verifica que todo está listo

En la terminal, uno por uno:

```bash
python --version        # Python 3.12.x
docker --version        # Docker version ...
docker run hello-world  # debe decir: Hello from Docker!
terraform version       # Terraform v1.x
minikube version        # minikube v1.x (desde la Clase 6)
git remote -v           # debe mostrar TU usuario, no dlemusg
```

Si los cuatro responden, estás listo. Si `terraform` o `minikube` dicen *command not found*, mira la sección 11 (reconstruir el contenedor).

## 7. Paso 5 · Abre tus aplicaciones: los puertos

Cuando una aplicación escucha en un puerto dentro del codespace (por ejemplo, Villa Nube en el 8080), GitHub la **reenvía**: te da una dirección web para abrirla desde tu navegador.

1. Arranca la aplicación (por ejemplo, la de la Clase 4, sección 10).
2. Abre la pestaña **PUERTOS** (junto a TERMINAL).
3. Busca el puerto: el curso ya deja etiquetados **8080** (*Aplicación del laboratorio*), **8081** (*Clase 5 · entorno desarrollo*) y **8082** (*Clase 5 · entorno pruebas*).
4. Pasa el mouse por la dirección y clic en el ícono del globo (**Open in Browser**). También puedes hacer clic en la notificación que aparece abajo a la derecha.

![Cómo llegas a tu aplicación](img-codespaces/puertos.png)

**Dentro de la terminal** sigue funcionando `localhost`: `curl localhost:8080/salud` habla directo con el contenedor, sin pasar por la dirección web.

**Visibilidad:** todos los puertos son **privados** por defecto: solo tú, con tu sesión de GitHub, puedes abrirlos. Si quieres mostrarle algo a un compañero un momento: clic derecho en el puerto → **Port Visibility** → **Public**, y al terminar vuelve a **Private**. Nunca publiques un puerto con datos reales.

## 8. Paso 6 · Ciclo de vida: detener, reabrir, borrar

![La vida de un codespace](img-codespaces/ciclo.png)

- **Se detiene solo** tras **30 minutos sin actividad** (escribir, mover el mouse o que la terminal imprima algo cuenta como actividad). Al detenerse deja de gastar horas.
- **Detenerlo a mano** al terminar (recomendado): en github.com/codespaces, **…** junto a tu codespace → **Stop codespace**. O en el editor: **☰** → paleta de comandos (`Ctrl + Shift + P`) → *Codespaces: Stop Current Codespace*.
- **Reabrirlo:** github.com/codespaces → clic en su nombre. Vuelve con tus archivos y lo que no subiste.
- **Se borra solo** si pasa **30 días detenido** sin usarse. GitHub avisa por correo un día antes.
- **Borrarlo a mano** cuando ya no lo uses: **…** → **Delete**. Libera almacenamiento. Lo que no hayas subido con `git push` se pierde.

**Regla de oro del curso:** al final de cada sesión, `git push` y **Stop**. Un codespace por persona es suficiente; borra los que sobren.

## 9. Paso 7 · Guarda tu trabajo en GitHub

Desde la terminal del codespace (Git ya está configurado con tu cuenta, no pide contraseña):

```bash
git status                       # qué cambió
git add .                        # preparar todo
git commit -m "Clase 5: mi plan de desarrollo"
git push                         # subir a TU fork
```

O con la interfaz: ícono de **ramas** (control de código fuente) en la barra izquierda → escribe el mensaje → **Commit** → **Sync Changes**.

Después del push, en tu fork, pestaña **Actions**, verás correr los pipelines de las clases 4 y 5 con tu código.

**Traer las novedades del profesor.** Cuando el repo del curso tenga material nuevo: en tu fork en GitHub, botón **Sync fork** → **Update branch**. Luego, en la terminal del codespace: `git pull`.
## 10. Comandos de cada clase en el codespace

Todo se corre desde la raíz del fork (`/workspaces/Estud-IA-Nube-Int`). Si te pierdes: `cd /workspaces/Estud-IA-Nube-Int`.

### Clase 3 · Contenedores

```bash
cd clases/clase-03/villa-nube
docker build -t villa-nube/tramites:1.0.0 .
docker run -d -p 8080:8080 --name vn villa-nube/tramites:1.0.0
curl localhost:8080/salud            # o abre el puerto 8080 en PUERTOS
docker rm -f vn                      # al terminar
```

### Clase 4 · Compose y pruebas

```bash
cd /workspaces/Estud-IA-Nube-Int/clases/clase-04/villa-nube
docker compose up -d --build         # API + base de datos
bash scripts/verificar.sh            # pruebas de aceptación P1 a P4
docker compose down                  # apaga (los datos se conservan)
```

### Clase 5 · Terraform

```bash
cd /workspaces/Estud-IA-Nube-Int/clases/clase-05/infra-local
terraform init
terraform workspace new desarrollo
terraform plan  -var-file=proyectos/villa-nube.tfvars -var-file=entornos/desarrollo.tfvars
terraform apply -var-file=proyectos/villa-nube.tfvars -var-file=entornos/desarrollo.tfvars
# abre el puerto 8081 en PUERTOS
terraform destroy -var-file=proyectos/villa-nube.tfvars -var-file=entornos/desarrollo.tfvars
```

**Reto opcional de la Clase 5 (plan de AWS sin cuenta):**

```bash
cd /workspaces/Estud-IA-Nube-Int/clases/clase-05/aws-opcional
bash sin-cuenta/plan-sin-cuenta.sh tu-usuario pruebas
```

**Antes de cerrar:** `docker ps` debe estar vacío o con lo que quieras conservar, y `terraform destroy` hecho. Lo que dejes encendido se apaga cuando el codespace se detiene, pero es buena costumbre de arquitectura no dejar recursos huérfanos.

## 11. Cuando el entorno cambia: reconstruir el contenedor

El profesor puede actualizar la receta `.devcontainer/devcontainer.json` (por ejemplo, en la Clase 5 se agregó Terraform). Un codespace creado **antes** del cambio no lo tiene. Dos caminos:

1. **Reconstruir** (conserva tus archivos): trae primero el cambio (*Sync fork* + `git pull`), luego `Ctrl + Shift + P` → **Codespaces: Rebuild Container**. Tarda unos minutos.
2. **Crear uno nuevo** y borrar el viejo, después de hacer `git push` de lo que tengas.

## 12. Abrirlo en VS Code de escritorio (opcional)

Si tienes VS Code instalado y prefieres trabajar fuera del navegador:

1. Instala la extensión **GitHub Codespaces** en VS Code.
2. En github.com/codespaces, **…** junto a tu codespace → **Open in Visual Studio Code**.
3. Acepta el inicio de sesión con GitHub.

El código sigue corriendo en la nube; VS Code solo es la ventana. Los puertos se reenvían a `localhost` de tu computador.

## 13. Cuidar las horas: buenas prácticas

| Práctica | Por qué |
|---|---|
| Elige **2-core** | Gasta la mitad de horas que 4-core y basta para el curso |
| **Stop** al terminar la sesión | No esperas 30 min de inactividad gastando horas |
| **Un solo** codespace por persona | Cada uno ocupa almacenamiento aunque esté detenido |
| **Borra** los que no uses | Libera almacenamiento de tu cuota de 15 GB-mes |
| Baja el tiempo de inactividad | Settings → Codespaces → *Default idle timeout*: 15 min es buen valor |
| Baja la retención | Settings → Codespaces → *Default retention period*: por ejemplo 7 días |
| Revisa tu consumo cada mes | Settings → Billing → uso de Codespaces |
| No configures pago para el curso | Sin método de pago no hay cobros sorpresa |

## 14. Solución de problemas

| Síntoma | Qué hacer |
|---|---|
| No aparece la pestaña Codespaces en **Code** | Inicia sesión en GitHub. Si estás en una cuenta de organización, puede estar desactivado: usa tu cuenta personal |
| *You don't have access to create codespaces* en el repo del curso | Crea el codespace en **tu fork**, no en el repo del profesor |
| La creación se queda cargando más de 10 min | Recarga la página. Si persiste, borra ese codespace y crea uno nuevo |
| `terraform: command not found` | Tu codespace es anterior a la Clase 5: reconstruye el contenedor (sección 11) |
| `Cannot connect to the Docker daemon` | Espera un minuto tras abrir el codespace (Docker arranca). Si sigue: Rebuild Container |
| El puerto no aparece en PUERTOS | La app no arrancó: `docker ps` y `docker logs <nombre>`. También puedes **Add Port** y escribir el número |
| El enlace del puerto pide iniciar sesión | Es normal: el puerto es privado. Usa la misma cuenta de GitHub del codespace |
| `git push` dice *Permission denied* o 403 | Estás en un codespace del repo del profesor. Revisa `git remote -v`: debe tener tu usuario |
| Los pipelines no corren en mi fork | Pestaña **Actions** del fork → habilitar workflows (sección 3) |
| El editor dice *Disconnected* | Se cayó internet o se detuvo por inactividad. Recarga; tus archivos siguen ahí |
| *You've used 100% of included services* | Se acabó la cuota del mes. Trabaja en pareja o en tu equipo local hasta el próximo mes; borra codespaces que no uses |
| Mi codespace desapareció | Pasó el periodo de retención detenido. Crea uno nuevo; lo subido con push está en tu fork |

## 15. Lista de chequeo

- [ ] Tengo mi fork en `github.com/mi-usuario/Estud-IA-Nube-Int`.
- [ ] Habilité GitHub Actions en mi fork.
- [ ] Creé un codespace de **2 núcleos** desde mi fork.
- [ ] `docker run hello-world` y `terraform version` funcionan.
- [ ] Abrí una aplicación desde la pestaña PUERTOS y el puerto está **privado**.
- [ ] Hice un commit y un push de prueba, y lo veo en mi fork.
- [ ] Sé detener mi codespace y dónde ver mi consumo.
- [ ] Ajusté el tiempo de inactividad y la retención en mis Settings.

## 16. Para saber más

- Documentación oficial: **docs.github.com/es/codespaces** (en español).
- Facturación y cuota gratuita: *About billing for GitHub Codespaces*.
- Puertos: *Forwarding ports in your codespace*.
- Ciclo de vida: *Understanding the codespace lifecycle*.

Datos de cuotas y tiempos verificados en la documentación de GitHub en noviembre de 2026; GitHub puede cambiarlos.
