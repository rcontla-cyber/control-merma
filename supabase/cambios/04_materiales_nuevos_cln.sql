-- =====================================================================
-- Control de Merma · Cambio 04: agregar materiales nuevos de CLN
-- Estado: PROPUESTO. No aplicado. Requiere autorización antes de correr.
-- Fuente: Materiales_CLN.XLS (723 códigos). El catálogo ya tenía 720.
-- Solo se agregan los 3 códigos que no existen. No se modifica ni
-- duplica ningún código existente.
-- =====================================================================

-- ---------- APLICAR ----------
insert into public.materiales(codigo, nombre, unidad, activo) values
  ('ETIQ1162', 'ETIQUETA TOMATE GRAPE CON 1PTA TOMMY´S', 'PZA', true),
  ('FILM1048', 'FILM TOMATE GRAPE CON 12/2LB BIOPAPEL CONCERTO WINDSET', 'PZA', true),
  ('FILM1049', 'FILM TOMATE GRAPE ORG 15/1PTA ZFLM1589 SUNSET ANGEL', 'PZA', true)
on conflict (codigo) do nothing;

-- Verificación: debe dar 723.
select count(*) from public.materiales;

-- ---------- REVERTIR ----------
-- delete from public.materiales
--  where codigo in ('ETIQ1162','FILM1048','FILM1049')
--    and not exists (select 1 from public.movimientos_merma m where m.material_codigo = materiales.codigo);
