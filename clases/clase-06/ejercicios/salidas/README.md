# Salidas guardadas del ensayo completo

Lo que mostró la terminal en un ensayo real de toda la Clase 6, en un minikube de GitHub Actions (`scripts/ensayo-completo.sh`). Sirven para:

- hacer la clase **sin minikube**: cada ejercicio de la guía te dice qué archivo leer;
- comparar con lo que ves en tu equipo cuando algo no coincide.

| Archivo | Ejercicio |
| --- | --- |
| `00-instalacion.txt` | Verificación de la instalación y construcción de las cuatro versiones |
| `01-despliegue-inicial.txt` | Ejercicio 2: base de datos, Villa Nube con 3 réplicas y prueba de humo |
| `02-autorreparacion.txt` | Ejercicio 2, paso 7: borrar un pod |
| `03-rolling-1.1.0-se-detiene.txt` · `04-reversion-1.1.0.txt` | Ejercicio 3 |
| `05-1.2.0-error-oculto.txt` · `06-reversion-1.2.0.txt` | Ejercicio 4 |
| `07-canary.txt` | Ejercicio 8 |
| `08-sonda-bien-disenada.txt` · `09-sonda-mal-disenada.txt` | Ejercicio 6 |
| `10-blue-green.txt` · `11-migracion-no-se-revierte.txt` · `12-desplegar-con-reversion.txt` | Retos |
| `13-completa-el-deployment.txt` · `14-proyectos-de-practica.txt` | Ejercicios 5 y 7 |
| `resumen.txt` | Las comprobaciones del ensayo, una por línea |

**Ojo con las direcciones.** En el ensayo la URL es `http://192.168.49.2:3xxxx` porque corrió en Linux. En Windows y macOS verás `http://127.0.0.1:xxxxx` (el túnel de `minikube service --url`). Los nombres de los pods y los números exactos (cuántas peticiones fallan en el canary, cuántos reinicios) cambian en cada corrida.

> Material de apoyo generado con asistencia de IA y revisado por el profesor del curso.
