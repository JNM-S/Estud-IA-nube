// Parcero · tutorías entre estudiantes
// Problema: quien entiende un tema y quien lo necesita no se encuentran.
// Regla del negocio: cada solicitud dice la materia, el tema y cómo contactar.

module.exports = {
  id: "parcero",
  nombre: "Parcero",
  eslogan: "Pide una mano con ese tema que no te sale",
  icono: "📚",
  color: "#16a34a",
  tabla: "tutorias",
  titulo: "Pedir una tutoría",
  tituloLista: "Solicitudes abiertas",
  boton: "Publicar solicitud",
  campos: [
    { nombre: "estudiante", etiqueta: "Tu nombre", tipo: "texto", requerido: true },
    { nombre: "materia", etiqueta: "Materia", tipo: "opcion", requerido: true, opciones: ["Programación", "Matemáticas", "Bases de datos", "Inglés", "Nube"] },
    { nombre: "tema", etiqueta: "Tema", tipo: "texto", requerido: true },
    { nombre: "detalle", etiqueta: "¿Qué necesitas?", tipo: "parrafo", requerido: false },
    { nombre: "contacto", etiqueta: "Contacto (correo o celular)", tipo: "texto", requerido: true },
  ],
};
