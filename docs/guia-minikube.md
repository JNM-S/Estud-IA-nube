# Guía de instalación · minikube y kubectl (Clase 6)

En la Clase 6 usamos **Kubernetes en tu propio computador**, con **minikube**. No necesitas cuenta en la nube y no cuesta nada. Haz esta guía **antes de la clase**: la primera vez tarda entre 10 y 20 minutos, sobre todo por las descargas.

**¿Qué vas a instalar?**

| Herramienta | Para qué sirve |
| --- | --- |
| **minikube** | Crea un clúster de Kubernetes pequeño (de un solo nodo) dentro de tu Docker Desktop |
| **kubectl** | El comando con el que le hablas a Kubernetes: «crea esto», «muéstrame aquello», «vuelve atrás» |
| Docker Desktop | Ya lo tienes desde la Clase 3. minikube lo usa por dentro |

**¿Qué necesita tu computador?** Docker Desktop funcionando, unos **2 GB de memoria libre** y **20 GB de disco**. Si tu computador tiene 8 GB de RAM o menos, cierra otros programas pesados (navegador con muchas pestañas, juegos) antes de encender minikube. Si no se puede, usa Codespaces (paso 6).

## 1 · Docker Desktop encendido

Abre Docker Desktop y espera a que diga **Engine running**. En una terminal (en Windows, **Git Bash**):

```bash
docker run hello-world
```

Debe aparecer `Hello from Docker!`. Si no, vuelve a la guía de la Clase 3.

## 2 · Instalar minikube y kubectl

| Tu sistema | Comandos |
| --- | --- |
| **Windows** | Abre **PowerShell** y escribe:<br>`winget install Kubernetes.minikube`<br>`winget install Kubernetes.kubectl`<br>Cierra **todas** las terminales y abre Git Bash de nuevo |
| **macOS** | `brew install minikube` (instala también kubectl) |
| **Linux** | `curl -LO https://github.com/kubernetes/minikube/releases/latest/download/minikube-linux-amd64`<br>`sudo install minikube-linux-amd64 /usr/local/bin/minikube && rm minikube-linux-amd64`<br>Para kubectl, sigue la guía oficial: kubernetes.io/docs/tasks/tools |

Comprueba en una terminal nueva:

```bash
minikube version
kubectl version --client
```

Las dos deben mostrar un número de versión.

> **¿Windows dice que `winget` no existe?** Actualiza «Instalador de aplicación» desde Microsoft Store, o descarga el instalador `.exe` de minikube desde minikube.sigs.k8s.io/docs/start. Si kubectl no se instala, puedes usar `minikube kubectl --` en su lugar: por ejemplo, `minikube kubectl -- get nodes`.

## 3 · Encender el clúster

```bash
minikube start --driver=docker
```

La primera vez descarga cerca de 1 GB y tarda varios minutos. Al final debe decir algo como:

```text
🏄  Done! kubectl is now configured to use "minikube" cluster and "default" namespace by default
```

Comprueba que el nodo está listo:

```bash
kubectl get nodes
```

```text
NAME       STATUS   ROLES           AGE   VERSION
minikube   Ready    control-plane   1m    v1.3x.x
```

**Si tu computador tiene poca memoria** y `minikube start` falla, prueba con menos: `minikube start --driver=docker --memory=2048`.

## 4 · Descargar la carpeta de la clase y construir las imágenes

```bash
cd estudia-nube              # la carpeta del curso que clonaste en la Clase 3
git pull                     # trae clases/clase-06
cd clases/clase-06
bash scripts/construir-imagenes.sh
```

Construye las versiones 1.0.0, 1.1.0 y 1.2.0 de Villa Nube **dentro de minikube**. La primera tarda 1 o 2 minutos; las otras, segundos.

> ¿Por qué no basta con `docker build`? minikube tiene su propio Docker adentro y no ve las imágenes de tu Docker Desktop. `minikube image build` construye directamente donde Kubernetes las busca.

## 5 · Verificar todo

```bash
bash scripts/verificar-instalacion.sh
```

Debe terminar con `Todo listo para la Clase 6.` Si algo sale con ✘, la línea siguiente te dice qué hacer. Si no lo resuelves, **copia el resultado completo en el chat del curso** antes de la clase.

## 6 · Plan B · Codespaces (si no puedes instalar)

Codespaces ya trae Docker, Terraform, minikube y kubectl.

1. En **tu fork** del repositorio: **Code** → **Codespaces** → **Create codespace on main**. Usa máquina de **2 núcleos** o más.
2. Si ya tenías un codespace de clases anteriores, **crea uno nuevo**: el anterior no trae minikube.
3. En la terminal del codespace: `minikube start` y luego sigue desde el paso 4.

Detalles en la [guía de Codespaces](guia-codespaces.md).

## 7 · Antes de apagar el computador

minikube consume memoria mientras está encendido. Cuando termines:

```bash
minikube stop       # lo apaga; tus objetos y las imágenes se conservan
minikube start      # lo enciende de nuevo (mucho más rápido que la primera vez)
```

`minikube delete` lo borra **todo** (el clúster y las imágenes construidas). Úsalo solo si algo quedó muy mal y quieres empezar de cero.

## Si algo falla

| Lo que pasa | Qué hacer |
| --- | --- |
| `Exiting due to PROVIDER_DOCKER_NOT_RUNNING` | Docker Desktop está cerrado o aún arrancando. Ábrelo y espera *Engine running* |
| `Exiting due to RSRC_INSUFFICIENT_...MEMORY` | Poca memoria: cierra programas y usa `--memory=2048`, o ve a Codespaces |
| `minikube: command not found` después de instalar | Cierra y vuelve a abrir la terminal (en Windows, todas) |
| `kubectl get nodes` dice `connection refused` | minikube está apagado: `minikube start` |
| `Unable to connect to the server` y usaste otro Kubernetes antes | `kubectl config use-context minikube` |
| Se queda mucho tiempo en `Pulling base image` | Es la descarga de la primera vez. Si pasan más de 20 minutos, revisa tu conexión y vuelve a intentar |
| En Windows, `minikube service ... --url` no termina | Es normal: en Windows deja abierto un túnel. Copia la dirección y **deja esa terminal abierta**; trabaja en otra |

> Material de apoyo generado con asistencia de IA y revisado por el profesor del curso.
