-- Antojo · tabla "pedidos"
-- Cómo usarlo (Misión 1):
--   1. En Supabase abre "SQL Editor" (menú de la izquierda) y crea una consulta nueva (New query).
--   2. Pega TODO este archivo y presiona "Run".
--   3. Debe decir "Success. No rows returned". Revisa la tabla en "Table Editor".
-- Puedes correrlo otra vez: borra la tabla y la crea de nuevo con los datos de ejemplo.

drop table if exists pedidos;

create table pedidos (
  id         bigint generated always as identity primary key,  -- número único que pone la base de datos
  creado_en  timestamptz not null default now(),               -- cuándo se creó el registro
  cliente    text not null check (char_length(cliente) <= 120),
  producto   text not null,
  cantidad   integer not null check (cantidad between 1 and 20),  -- la regla también vive en la base de datos
  telefono   text not null,
  entrega    date
);

-- Seguridad: activamos RLS (Row Level Security) SIN políticas.
-- Resultado: nadie puede leer ni escribir esta tabla con las llaves públicas de Supabase.
-- Solo tu API entra, porque se conecta con el usuario dueño de la base de datos (DATABASE_URL).
alter table pedidos enable row level security;

-- Datos de ejemplo para que la app no arranque vacía
insert into pedidos (cliente, producto, cantidad, telefono, entrega) values
  ('Mariana Toro', 'Brownie', 6, '300 111 2233', current_date + 2),
  ('Felipe Arango', 'Cheesecake', 1, '310 444 5566', current_date + 3),
  ('Sara Henao', 'Galletas de avena', 12, '320 777 8899', null);
