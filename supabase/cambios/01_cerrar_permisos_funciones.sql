-- =====================================================================
-- Control de Merma · Cambio 01: cerrar permisos sobrantes de funciones
-- Estado: APLICADO en producción el 2026-12-10 con autorización del responsable operativo.
-- Impacto esperado en la app: ninguno.
-- =====================================================================

-- ---------- APLICAR ----------
begin;

-- registrar_merma es la función vieja sin ID anti-duplicados.
-- La app usa registrar_merma_segura, que la llama por dentro como
-- SECURITY DEFINER, así que seguirá funcionando sin este permiso.
revoke execute on function public.registrar_merma(text, text, integer, date, integer) from public, anon, authenticated;

-- mi_rol: la usan las políticas RLS de usuarios con sesión.
-- Se quita a visitantes sin sesión y se deja a usuarios autenticados.
revoke execute on function public.mi_rol() from public, anon;
grant  execute on function public.mi_rol() to authenticated;

-- tengo_cultivo: no la usa nada hoy; se deja solo a usuarios autenticados.
revoke execute on function public.tengo_cultivo(text) from public, anon;
grant  execute on function public.tengo_cultivo(text) to authenticated;

-- Verificación: debe mostrar anon=false en las tres
-- y authenticated=false solo en registrar_merma.
select p.proname,
       has_function_privilege('anon', p.oid, 'EXECUTE') as anon,
       has_function_privilege('authenticated', p.oid, 'EXECUTE') as authenticated
from pg_proc p join pg_namespace n on n.oid = p.pronamespace
where n.nspname = 'public' and p.proname in ('registrar_merma','mi_rol','tengo_cultivo');

commit;

-- ---------- REVERTIR (solo si algo falla) ----------
-- begin;
-- grant execute on function public.registrar_merma(text, text, integer, date, integer) to public;
-- grant execute on function public.mi_rol() to public;
-- grant execute on function public.tengo_cultivo(text) to public;
-- commit;
