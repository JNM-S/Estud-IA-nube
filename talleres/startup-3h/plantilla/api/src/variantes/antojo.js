// Antojo · catálogo y pedidos para un emprendimiento de comida (repostería, almuerzos)
// Problema: los pedidos llegan por Instagram y WhatsApp y se pierden entre mensajes.
// Regla del negocio: se piden entre 1 y 20 unidades.

module.exports = {
  id: "antojo",
  nombre: "Antojo",
  eslogan: "Pide tu postre favorito en un minuto",
  icono: "🧁",
  color: "#db2777",
  tabla: "pedidos",
  titulo: "Nuevo pedido",
  tituloLista: "Pedidos recibidos",
  boton: "Hacer pedido",
  campos: [
    { nombre: "cliente", etiqueta: "Tu nombre", tipo: "texto", requerido: true },
    { nombre: "producto", etiqueta: "Producto", tipo: "opcion", requerido: true, opciones: ["Brownie", "Torta de zanahoria", "Galletas de avena", "Cheesecake"] },
    { nombre: "cantidad", etiqueta: "Cantidad", tipo: "numero", requerido: true, minimo: 1, maximo: 20 },
    { nombre: "telefono", etiqueta: "Celular", tipo: "texto", requerido: true },
    { nombre: "entrega", etiqueta: "Fecha de entrega", tipo: "fecha", requerido: false },
  ],
};
