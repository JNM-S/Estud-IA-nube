-- Huellitas · tabla "mascotas"
-- Cómo usarlo (Misión 1):
--   1. En Supabase abre "SQL Editor" (menú de la izquierda) y crea una consulta nueva (New query).
--   2. Pega TODO este archivo y presiona "Run".
--   3. Debe decir "Success. No rows returned". Revisa la tabla en "Table Editor".
-- Puedes correrlo otra vez: borra la tabla y la crea de nuevo con los datos de ejemplo.

drop table if exists mascotas;

create table mascotas (
  id         bigint generated always as identity primary key,  -- número único que pone la base de datos
  creado_en  timestamptz not null default now(),               -- cuándo se creó el registro
  nombre      text not null check (char_length(nombre) <= 120),
  especie     text not null,
  edad        integer not null check (edad between 0 and 25),
  descripcion text,
  contacto    text not null
);

-- Seguridad: activamos RLS (Row Level Security) SIN políticas.
-- Resultado: nadie puede leer ni escribir esta tabla con las llaves públicas de Supabase.
-- Solo tu API entra, porque se conecta con el usuario dueño de la base de datos (DATABASE_URL).
alter table mascotas enable row level security;

-- Datos de ejemplo para que la app no arranque vacía
insert into mascotas (nombre, especie, edad, descripcion, contacto) values
  ('Canela', 'Perro', 3, 'Juguetona, ya sabe pasear con correa', 'Fundación Patitas · 300 555 1212'),
  ('Michi', 'Gato', 1, 'Tranquilo, le encanta dormir al sol', 'Fundación Patitas · 300 555 1212'),
  ('Lucas', 'Perro', 8, 'Abuelito noble, busca un hogar tranquilo', 'Refugio El Retiro · 311 999 0000');
