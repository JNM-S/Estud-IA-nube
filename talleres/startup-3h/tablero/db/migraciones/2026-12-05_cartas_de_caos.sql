-- Para una base que ya tenía db/tablero.sql antes de las cartas de caos.
-- Pégalo en el SQL Editor de Supabase y pulsa Run. Una base nueva no lo necesita: tablero.sql ya lo trae.

alter table actividad drop constraint if exists actividad_tipo_check;
alter table actividad add constraint actividad_tipo_check
  check (tipo in ('registro', 'mision', 'orbita', 'reloj', 'caos'));

create table if not exists cartas_caos (
  id          bigint generated always as identity primary key,
  equipo_id   bigint not null references equipos (id) on delete cascade,
  carta_id    text not null,
  lanzada_en  timestamptz not null default now(),
  resuelta_en timestamptz,
  unique (equipo_id, carta_id)
);
alter table cartas_caos enable row level security;

-- Si la API entra con un usuario propio (no el dueño), dale acceso igual que a las demás tablas.
-- Cambia tablero_api por el nombre de tu usuario, o borra este bloque si usas el dueño.
do $$
begin
  if exists (select 1 from pg_roles where rolname = 'tablero_api') then
    grant select, insert, update, delete on cartas_caos to tablero_api;
    drop policy if exists tablero_api_todo on cartas_caos;
    create policy tablero_api_todo on cartas_caos for all to tablero_api using (true) with check (true);
  end if;
end $$;
