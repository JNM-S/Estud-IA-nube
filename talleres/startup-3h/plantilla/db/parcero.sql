-- Parcero · tabla "tutorias"
-- Cómo usarlo (Misión 1):
--   1. En Supabase abre "SQL Editor" (menú de la izquierda) y crea una consulta nueva (New query).
--   2. Pega TODO este archivo y presiona "Run".
--   3. Debe decir "Success. No rows returned". Revisa la tabla en "Table Editor".
-- Puedes correrlo otra vez: borra la tabla y la crea de nuevo con los datos de ejemplo.

drop table if exists tutorias;

create table tutorias (
  id         bigint generated always as identity primary key,  -- número único que pone la base de datos
  creado_en  timestamptz not null default now(),               -- cuándo se creó el registro
  estudiante text not null check (char_length(estudiante) <= 120),
  materia    text not null,
  tema       text not null,
  detalle    text,
  contacto   text not null
);

-- Seguridad: activamos RLS (Row Level Security) SIN políticas.
-- Resultado: nadie puede leer ni escribir esta tabla con las llaves públicas de Supabase.
-- Solo tu API entra, porque se conecta con el usuario dueño de la base de datos (DATABASE_URL).
alter table tutorias enable row level security;

-- Datos de ejemplo para que la app no arranque vacía
insert into tutorias (estudiante, materia, tema, detalle, contacto) values
  ('Juan Pablo Mejía', 'Bases de datos', 'Llaves foráneas', 'No entiendo cuándo usar ON DELETE CASCADE', 'juanp@correo.com'),
  ('Valentina Ochoa', 'Nube', 'Variables de entorno', 'Mi app funciona local pero no en Render', '315 222 3344'),
  ('Esteban Zapata', 'Programación', 'Async / await', null, 'esteban@correo.com');
