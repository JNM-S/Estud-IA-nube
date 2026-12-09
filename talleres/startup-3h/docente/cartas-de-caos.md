# Cartas de caos

> **Con el tablero en vivo** no hace falta imprimirlas: en `/facilitador` → **☄️ Cartas de caos** → **Lanzar meteorito**, y a cada equipo le cae una al azar en la proyección y en su portátil. Las cartas del tablero están en [`tablero/api/src/cartas.js`](../tablero/api/src/cartas.js): si cambias una aquí, cámbiala también allá.

Imprime cada carta y recórtala. Durante las misiones 2, 3 y 4, cuando un equipo termine antes, saca una carta al azar y entrégasela. Tienen 5 minutos para responder en la cartulina o resolverlo en vivo.

---

**🔑 Se filtró la llave**
Alguien pegó la `DATABASE_URL` en el grupo de WhatsApp del curso.
→ ¿Qué hacen en los próximos 5 minutos? Háganlo de verdad: cambien la contraseña en Supabase y actualicen Render.
*Respuesta esperada: Reset database password en Supabase → nueva cadena → Environment en Render → Save, rebuild and deploy. Comprobar /salud.*

---

**💤 La API se durmió**
Tu primer cliente del día abre la app y espera 50 segundos.
→ ¿Por qué pasa? Den dos soluciones: una gratis y una pagada. ¿Cuál es honesta con el proveedor?
*Respuesta esperada: el plan gratuito de Render apaga la instancia tras 15 min sin tráfico. Pagada: instancia de pago sin apagado. "Gratis": un ping periódico (discutir que va contra el espíritu del plan gratuito).*

---

**📈 Salimos en televisión**
Mañana tu app tendrá 10.000 visitas en una hora.
→ ¿Qué pieza se cae primero: Vercel, Render o Supabase? ¿Por qué?
*Respuesta esperada: Vercel sirve archivos estáticos desde CDN y aguanta; la API en una sola instancia gratuita es el cuello de botella; luego las conexiones a la base de datos (por eso existe el pooler).*

---

**🚪 La puerta abierta**
Un compañero dice: «Si quito CORS_ORIGIN funciona igual, ¿para qué sirve?».
→ Demuéstrenle qué protege CORS y qué NO protege.
*Respuesta esperada: CORS lo aplica el navegador; impide que otra página web use tu API desde el navegador de una víctima. Con curl o Postman se puede llamar igual: no reemplaza la autenticación.*

---

**🌎 ¿Dónde están mis datos?**
El dueño del negocio pregunta en qué país quedan los datos de sus clientes.
→ Encuentren la región en Supabase y en Render. ¿Qué implica guardar datos personales de colombianos fuera del país?
*Respuesta esperada: East US (Virginia). Ley 1581 de 2012 (habeas data): autorización del titular, finalidad, transferencia internacional a países con nivel adecuado de protección.*

---

**🔁 Volver atrás**
Desplegaste una versión con un error y los clientes ya lo están viendo.
→ ¿Cómo vuelven a la versión anterior en Render sin tocar el código? ¿Y en Vercel?
*Respuesta esperada: Render → Events → Rollback a un despliegue anterior. Vercel → Deployments → Promote/Instant Rollback a un despliegue anterior.*

---

**💸 Se acabó lo gratis**
El proveedor de la API cambia su plan gratuito por uno de pago.
→ ¿Qué tendrían que cambiar para mover la API a otra plataforma? Listen archivos y configuraciones.
*Respuesta esperada: casi nada del código (solo lee variables de entorno). Hay que recrear el servicio, las variables, el health check y el deploy hook. Moraleja: la configuración fuera del código facilita salir del proveedor.*

---

**🧪 El test mentiroso**
Alguien propone borrar las pruebas que fallan «para poder desplegar rápido».
→ ¿Qué responden? ¿Qué pasaría en la Misión 4 si no hubiera pruebas?
*Respuesta esperada: sin pruebas el pipeline despliega todo; el error de validar.js habría llegado a producción.*
