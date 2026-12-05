// Cartas de caos: retos sorpresa que el facilitador lanza como una lluvia de meteoritos.
// Las mismas cartas de docente/cartas-de-caos.md. La «respuesta» solo la ve el facilitador.

const cartas = [
  {
    id: "llave",
    emoji: "🔑",
    titulo: "Se filtró la llave",
    situacion: "Alguien pegó la DATABASE_URL en el grupo de WhatsApp del curso.",
    reto: "¿Qué hacen en los próximos 5 minutos? Háganlo de verdad: cambien la contraseña en Supabase y actualicen Render.",
    respuesta: "Reset database password en Supabase → nueva cadena → Environment en Render → Save, rebuild and deploy. Comprobar /salud.",
  },
  {
    id: "dormida",
    emoji: "💤",
    titulo: "La API se durmió",
    situacion: "Tu primer cliente del día abre la app y espera 50 segundos.",
    reto: "¿Por qué pasa? Den dos soluciones: una gratis y una pagada. ¿Cuál es honesta con el proveedor?",
    respuesta: "El plan gratuito de Render apaga la instancia tras 15 min sin tráfico. Pagada: instancia sin apagado. «Gratis»: un ping periódico (va contra el espíritu del plan gratuito).",
  },
  {
    id: "television",
    emoji: "📈",
    titulo: "Salimos en televisión",
    situacion: "Mañana tu app tendrá 10.000 visitas en una hora.",
    reto: "¿Qué pieza se cae primero: Vercel, Render o Supabase? ¿Por qué?",
    respuesta: "Vercel sirve estáticos desde CDN y aguanta; la API en una sola instancia gratuita es el cuello de botella; luego las conexiones a la base de datos (por eso existe el pooler).",
  },
  {
    id: "puerta",
    emoji: "🚪",
    titulo: "La puerta abierta",
    situacion: "Un compañero dice: «Si quito CORS_ORIGIN funciona igual, ¿para qué sirve?».",
    reto: "Demuéstrenle qué protege CORS y qué NO protege.",
    respuesta: "CORS lo aplica el navegador: impide que otra página use tu API desde el navegador de una víctima. Con curl o Postman se llama igual: no reemplaza la autenticación.",
  },
  {
    id: "datos",
    emoji: "🌎",
    titulo: "¿Dónde están mis datos?",
    situacion: "El dueño del negocio pregunta en qué país quedan los datos de sus clientes.",
    reto: "Encuentren la región en Supabase y en Render. ¿Qué implica guardar datos personales de colombianos fuera del país?",
    respuesta: "East US (Virginia). Ley 1581 de 2012 (habeas data): autorización del titular, finalidad, transferencia internacional a países con nivel adecuado de protección.",
  },
  {
    id: "atras",
    emoji: "🔁",
    titulo: "Volver atrás",
    situacion: "Desplegaste una versión con un error y los clientes ya lo están viendo.",
    reto: "¿Cómo vuelven a la versión anterior en Render sin tocar el código? ¿Y en Vercel?",
    respuesta: "Render → Events → Rollback a un despliegue anterior. Vercel → Deployments → Instant Rollback / Promote a un despliegue anterior.",
  },
  {
    id: "gratis",
    emoji: "💸",
    titulo: "Se acabó lo gratis",
    situacion: "El proveedor de la API cambia su plan gratuito por uno de pago.",
    reto: "¿Qué tendrían que cambiar para mover la API a otra plataforma? Listen archivos y configuraciones.",
    respuesta: "Casi nada del código (solo lee variables de entorno). Recrear el servicio, las variables, el health check y el deploy hook. La configuración fuera del código facilita salir del proveedor.",
  },
  {
    id: "test",
    emoji: "🧪",
    titulo: "El test mentiroso",
    situacion: "Alguien propone borrar las pruebas que fallan «para poder desplegar rápido».",
    reto: "¿Qué responden? ¿Qué pasaría en la Misión 4 si no hubiera pruebas?",
    respuesta: "Sin pruebas el pipeline despliega todo: el error de validar.js habría llegado a producción.",
  },
];

const porId = new Map(cartas.map((c) => [c.id, c]));

// Lo que ve un equipo (sin la respuesta esperada)
const publica = (c) => ({ id: c.id, emoji: c.emoji, titulo: c.titulo, situacion: c.situacion, reto: c.reto });

module.exports = { cartas, porId, publica, MINUTOS: 5 };
