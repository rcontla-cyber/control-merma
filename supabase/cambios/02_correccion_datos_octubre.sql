-- =====================================================================
-- Control de Merma · Cambio 02: corrección de datos de octubre
-- Estado: APLICADO en producción el 2026-12-10 con autorización del responsable operativo.
--
-- Decisiones del responsable operativo (2026-12-10):
--  a) 4 capturas del 29-oct son PRUEBAS y no deben entrar al reporte:
--     - Administrador principal · Tomate Grape · BLSA0001 · 50
--     - Administrador principal · Tomate Grape · CTGC1002 · 50
--     - Iris Lorena · Tomate Grape · ETIQ1001 · 50
--     - Iris Lorena · Pepino Persa · ETIQ1001 · 60
--  b) La captura de Carlos Zamora del 30-oct (Preempaque · CTGC1014 · 1)
--     es merma REAL. Se registra el cierre de ese día para que entre
--     al reporte oficial (ya no puede cerrarse desde la app: >7 días).
--
-- No se borra ningún registro. Todo queda en la tabla auditoria.
-- =====================================================================

-- ---------- APLICAR ----------
begin;

-- Los triggers de sesión exigen usuario con sesión o service_role.
-- Esta marca solo vale dentro de esta transacción.
set local request.jwt.claim.role = 'service_role';

-- a) Marcar las 4 pruebas, guardando el antes y el después.
with objetivo as (
  select * from public.movimientos_merma
  where id in ('efc6d37b-1322-48b2-9053-f81290ea5dee',
               'd20fbf1f-e8d4-43e3-bc4d-e5a6aef621d1',
               'd22e1531-d795-40d1-9b4f-641794254c04',
               'd38ad636-b763-4f95-8e3e-386aed0c5c26')
    and es_prueba = false
), cambio as (
  update public.movimientos_merma m set es_prueba = true
  from objetivo o where m.id = o.id
  returning m.*
)
insert into public.auditoria(entidad, entidad_id, accion, actor_id, antes, despues)
select 'movimientos_merma', c.id::text, 'marcar_prueba_correccion_autorizada', null,
       to_jsonb(o), to_jsonb(c) || jsonb_build_object('nota','Autorizado por responsable operativo 2026-12-10: captura de prueba')
from cambio c join objetivo o on o.id = c.id;

-- b) Cierre del 30-oct para Carlos Zamora.
with nuevo as (
  insert into public.cierres_diarios(supervisor_id, fecha_merma)
  values ('c0a939a6-90bf-4c13-a429-0b905ee70ac7', '2026-10-30')
  on conflict (supervisor_id, fecha_merma) do nothing
  returning *
)
insert into public.auditoria(entidad, entidad_id, accion, actor_id, antes, despues)
select 'cierres_diarios', n.id::text, 'cierre_retroactivo_autorizado', null, null,
       to_jsonb(n) || jsonb_build_object('nota','Autorizado por responsable operativo 2026-12-10: merma real de Preempaque sin cierre')
from nuevo n;

-- Verificación: deben salir 4 filas con es_prueba=true y 1 cierre.
select 'movimiento' tipo, id::text, es_prueba::text detalle from public.movimientos_merma
where id in ('efc6d37b-1322-48b2-9053-f81290ea5dee','d20fbf1f-e8d4-43e3-bc4d-e5a6aef621d1',
             'd22e1531-d795-40d1-9b4f-641794254c04','d38ad636-b763-4f95-8e3e-386aed0c5c26')
union all
select 'cierre', id::text, fecha_merma::text from public.cierres_diarios
where supervisor_id='c0a939a6-90bf-4c13-a429-0b905ee70ac7' and fecha_merma='2026-10-30';

commit;

-- ---------- REVERTIR (solo si se necesita) ----------
-- begin;
-- set local request.jwt.claim.role = 'service_role';
-- update public.movimientos_merma set es_prueba = false
--  where id in ('efc6d37b-1322-48b2-9053-f81290ea5dee','d20fbf1f-e8d4-43e3-bc4d-e5a6aef621d1',
--               'd22e1531-d795-40d1-9b4f-641794254c04','d38ad636-b763-4f95-8e3e-386aed0c5c26');
-- delete from public.cierres_diarios
--  where id in (select entidad_id::uuid from public.auditoria where accion='cierre_retroactivo_autorizado');
-- insert into public.auditoria(entidad, entidad_id, accion, antes, despues)
--  values ('cambio_02','reversion','reversion_cambio_02',null,jsonb_build_object('nota','Cambio 02 revertido'));
-- commit;
