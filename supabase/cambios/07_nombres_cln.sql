-- =====================================================================
-- Control de Merma · Cambio 07: actualizar 13 nombres de materiales de CLN
-- Estado: APLICADO en producción el 2026-12-10 con autorización del responsable operativo (probado antes en pruebas).
-- Fuente: Materiales_CLN.XLS. Solo cambia el nombre del catálogo.
-- Las capturas ya registradas conservan el nombre con el que se capturaron.
-- Cada fila se actualiza solo si todavía tiene el nombre anterior.
-- =====================================================================

-- ---------- APLICAR ----------
with cambios(codigo, anterior, nuevo) as (values
  ('BOWL1012', 'BOWL GRAPE 1PTA ZTRY1094 SUNSET.', 'BOWL GRAPE 1PTA ZTRY1094 SUNSET'),
  ('CLAM1053', 'CLAMSHELL GRAPE 10OZ CHERUBS WG AMARILLA', 'CLAMSHELL GRAPE 10OZ CHERUBS BOTTOM AMARILLA 40211'),
  ('CPPO1005', 'CARTON PEPINO PERSA ORG 20 LB BULK DIVINE FLAVOR', 'CARTON PEPINO PERSA ORG 20 LB BULK KRAFT'),
  ('CTGC1002', 'CARTON TOMATE GRAPE CON 12/2LB MAGNIFICO', 'CARTON TOMATE GRAPE CON 12/2LB DIVINE FLAVOR'),
  ('CTTO1002', 'CARTON TOMATE TOV ORG 11LB DIVINE FLAVOR', 'CARTON TOMATE TOV ORG 11LB DIVINE FLAVOR MAQUINA'),
  ('CTTO1003', 'CARTÓN TOMATE TOV ORG 11LB DIVINE FLAVOR MANUAL', 'CARTON TOMATE TOV ORG 11LB DIVINE FLAVOR MANUAL'),
  ('ETIQ1022', 'ETIQUETA PEPINO EUROPEO ORG 2CT LOBLOW PCO', 'ETIQUETA PEPINO EUROPEO ORG 2CT COSTCO PCO'),
  ('ETIQ1092', 'ETIQUETA TOMATE GRAPE ORG 10OZ ZLAB2072 TARGET GG', 'ETIQUETA TOMATE GRAPE ORG 10OZ ZLAB2561 TARGET GG'),
  ('ETIQ1147', 'ETIQUETA TOMATE GRAPE CON 10OZ CHERUBS TOP', 'ETIQUETA TOMATE GRAPE CON 10OZ 7715 CHERUBS TOP'),
  ('ETIQ1151', 'ETIQUETA BERENJENA ORG PLU 94081 WHOLESUM MEXICO', 'ETIQUETA BERENJENA ORG PLU 94081 WHOLESUM MEXICO FT'),
  ('FILM1018', 'FILM TOMATE GRAPE CON 12/2LB CONCERTO WINDSET', 'FILM TOMATE GRAPE CON 12/2LB CONCERTO FAIR TRADE WINDSET'),
  ('FILM1021', 'FILM TOMATE MEDLEY CON 15/10OZ ZFLM1098 SUNSET WILD WONDERS TRANSPARENTE', 'FILM TOMATE MEDLEY CON 15/10OZ ZFLM1098 SUNSET WILD WONDERS.'),
  ('PELI1003', 'PELICULA PVC VITAFILM 38 CM X 650 MTS', 'PELICULA PVC VITAFILM 38 CM X 1,200 MTS')
), hecho as (
  update public.materiales m set nombre = c.nuevo
  from cambios c where m.codigo = c.codigo and m.nombre = c.anterior
  returning m.codigo
)
select count(*) as actualizados from hecho;

-- ---------- REVERTIR ----------
-- Misma consulta intercambiando: set nombre = c.anterior ... and m.nombre = c.nuevo
