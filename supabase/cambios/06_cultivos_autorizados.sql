-- =====================================================================
-- Control de Merma · Cambio 06: solo cultivos autorizados
-- Estado: APLICADO en producción el 2026-12-10 con autorización del responsable operativo (probado antes en pruebas).
--
-- Problema: registrar_merma aceptaba cualquier cultivo, aunque el
-- supervisor no lo tuviera asignado en usuario_cultivos, y también
-- cultivos desactivados. Las áreas sí se validaban.
-- Cambio (solo dentro de registrar_merma, que usa registrar_merma_segura):
--   1. El cultivo debe existir y estar activo.
--   2. Un supervisor solo puede capturar en sus cultivos asignados.
--      El administrador puede capturar en cualquiera (igual que en áreas).
-- Todo lo demás de la función queda idéntico.
-- =====================================================================

-- ---------- APLICAR ----------
CREATE OR REPLACE FUNCTION public.registrar_merma(p_cultivo_id text, p_material_codigo text, p_motivo_id integer, p_fecha_merma date, p_cantidad integer)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_usuario uuid;
  v_rol text;
  v_material record;
  v_motivo record;
  v_movimiento uuid;
  v_cerrado boolean;
  v_hoy date;
BEGIN
  v_usuario := auth.uid();

  IF v_usuario IS NULL THEN
    RAISE EXCEPTION 'Debes iniciar sesión';
  END IF;

  SELECT rol INTO v_rol
  FROM public.perfiles
  WHERE id = v_usuario
    AND activo = true
    AND rol IN ('supervisor', 'administrador');

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Usuario sin permiso para capturar';
  END IF;

  IF NOT EXISTS (
    SELECT 1
    FROM public.cultivos
    WHERE id = p_cultivo_id
      AND activo = true
  ) THEN
    RAISE EXCEPTION 'Cultivo no válido o desactivado';
  END IF;

  IF v_rol <> 'administrador' AND NOT EXISTS (
    SELECT 1
    FROM public.usuario_cultivos
    WHERE usuario_id = v_usuario
      AND cultivo_id = p_cultivo_id
  ) THEN
    RAISE EXCEPTION 'Cultivo no autorizado para esta cuenta';
  END IF;

  IF p_cantidad IS NULL OR p_cantidad <= 0 THEN
    RAISE EXCEPTION 'La cantidad debe ser positiva';
  END IF;

  v_hoy := (now() AT TIME ZONE 'America/Mazatlan')::date;

  IF p_fecha_merma IS NULL
     OR p_fecha_merma < v_hoy - 7
     OR p_fecha_merma > v_hoy THEN
    RAISE EXCEPTION 'Fecha fuera del rango permitido';
  END IF;

  SELECT codigo, nombre, unidad
  INTO v_material
  FROM public.materiales
  WHERE codigo = p_material_codigo
    AND activo = true;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Material inexistente o inactivo';
  END IF;

  SELECT id, descripcion, justificada
  INTO v_motivo
  FROM public.motivos_merma
  WHERE id = p_motivo_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Motivo de merma no válido';
  END IF;

  SELECT EXISTS (
    SELECT 1
    FROM public.cierres_diarios
    WHERE supervisor_id = v_usuario
      AND fecha_merma = p_fecha_merma
  )
  INTO v_cerrado;

  INSERT INTO public.movimientos_merma (
    supervisor_id,
    cultivo_id,
    material_codigo,
    motivo_id,
    fecha_merma,
    cantidad,
    material_nombre,
    unidad,
    motivo_descripcion,
    justificada,
    capturado_en,
    posterior_al_cierre
  )
  VALUES (
    v_usuario,
    p_cultivo_id,
    v_material.codigo,
    v_motivo.id,
    p_fecha_merma,
    p_cantidad,
    v_material.nombre,
    v_material.unidad,
    v_motivo.descripcion,
    v_motivo.justificada,
    now(),
    v_cerrado
  )
  RETURNING id INTO v_movimiento;

  RETURN v_movimiento;
END;
$function$;

-- Verificación: la función debe revisar usuario_cultivos y seguir cerrada al público.
select pg_get_functiondef('public.registrar_merma(text,text,integer,date,integer)'::regprocedure) like '%usuario_cultivos%' as revisa_autorizacion,
       has_function_privilege('authenticated','public.registrar_merma(text,text,integer,date,integer)'::regprocedure,'EXECUTE') as abierta_a_usuarios;

-- ---------- REVERTIR ----------
-- Volver a crear la función con el texto de supabase/esquema/esquema_produccion.sql
-- (sección "registrar_merma"), que es la versión anterior a este cambio.
