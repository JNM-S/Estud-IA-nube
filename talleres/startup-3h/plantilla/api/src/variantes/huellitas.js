// Huellitas · mascotas en adopción
// Problema: la fundación publica las mascotas en grupos de Facebook y la información se pierde.
// Regla del negocio: la edad se registra en años, entre 0 y 25.

module.exports = {
  id: "huellitas",
  nombre: "Huellitas",
  eslogan: "Encuentra a tu nuevo mejor amigo",
  icono: "🐾",
  color: "#ea580c",
  tabla: "mascotas",
  titulo: "Publicar una mascota",
  tituloLista: "Esperando hogar",
  boton: "Publicar",
  campos: [
    { nombre: "nombre", etiqueta: "Nombre de la mascota", tipo: "texto", requerido: true },
    { nombre: "especie", etiqueta: "Especie", tipo: "opcion", requerido: true, opciones: ["Perro", "Gato", "Otro"] },
    { nombre: "edad", etiqueta: "Edad (años)", tipo: "numero", requerido: true, minimo: 0, maximo: 25 },
    { nombre: "descripcion", etiqueta: "Cuéntanos de ella o de él", tipo: "parrafo", requerido: false },
    { nombre: "contacto", etiqueta: "Contacto de la fundación", tipo: "texto", requerido: true },
  ],
};
