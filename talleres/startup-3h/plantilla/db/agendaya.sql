-- AgendaYa · tabla "reservas"
-- Cómo usarlo (Misión 1):
--   1. En Supabase abre "SQL Editor" (menú de la izquierda) y crea una consulta nueva (New query).
--   2. Pega TODO este archivo y presiona "Run".
--   3. Debe decir "Success. No rows returned". Revisa la tabla en "Table Editor".
-- Puedes correrlo otra vez: borra la tabla y la crea de nuevo con los datos de ejemplo.

drop table if exists reservas;

create table reservas (
  id         bigint generated always as identity primary key,  -- número único que pone la base de datos
  creado_en  timestamptz not null default now(),               -- cuándo se creó el registro
  cliente    text not null check (char_length(cliente) <= 120),
  servicio   text not null,
  fecha      date not null,
  hora       text not null,
  nota       text
);

-- Regla del negocio: no puede haber dos reservas el mismo día a la misma hora.
-- Si alguien lo intenta, la base de datos lo rechaza y la API muestra un mensaje claro.
alter table reservas add constraint reservas_horario_unico unique (fecha, hora);

-- Seguridad: activamos RLS (Row Level Security) SIN políticas.
-- Resultado: nadie puede leer ni escribir esta tabla con las llaves públicas de Supabase.
-- Solo tu API entra, porque se conecta con el usuario dueño de la base de datos (DATABASE_URL).
alter table reservas enable row level security;

-- Datos de ejemplo para que la app no arranque vacía
insert into reservas (cliente, servicio, fecha, hora, nota) values
  ('Laura Gómez', 'Corte', current_date + 1, '9:00', 'Primera vez en el negocio'),
  ('Andrés Restrepo', 'Corte y barba', current_date + 1, '10:00', null),
  ('Camila Ríos', 'Tinte', current_date + 2, '15:00', 'Traigo la referencia en el celular');
