-- =====================================================================
-- Control de Merma · Cambio 03: Preempaque puede cerrar su jornada
-- Estado: APLICADO en producción el 2026-12-10 con autorización del responsable operativo.
--
-- Decisión del responsable operativo (2026-12-10):
--   Preempaque captura, consulta y descarga.
-- Problema: Preempaque podía capturar merma de área, pero
--   confirmar_cierre_diario solo aceptaba supervisor y administrador.
--   Sus capturas nunca entraban al reporte oficial.
-- Cambio: una sola línea, agregar 'preempaque' a los roles que cierran.
-- Todo lo demás de la función queda idéntico.
-- La app no requiere cambios: la pestaña Cierre ya aparece para Preempaque.
-- =====================================================================

-- ---------- APLICAR ----------
CREATE OR REPLACE FUNCTION public.confirmar_cierre_diario(p_fecha_merma date)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_usuario uuid := (SELECT auth.uid());
  v_hoy date;
  v_movimientos integer;
  v_cierre_id uuid;
BEGIN
  IF v_usuario IS NULL THEN
    RAISE EXCEPTION 'Debes iniciar sesión';
  END IF;

  IF NOT EXISTS (
    SELECT 1
    FROM public.perfiles
    WHERE id = v_usuario
      AND activo = true
      AND rol IN ('supervisor', 'preempaque', 'administrador')
  ) THEN
    RAISE EXCEPTION 'Usuario no autorizado para cerrar';
  END IF;

  v_hoy := (now() AT TIME ZONE 'America/Mazatlan')::date;

  IF p_fecha_merma IS NULL
     OR p_fecha_merma < v_hoy - 7
     OR p_fecha_merma > v_hoy THEN
    RAISE EXCEPTION 'Fecha fuera del rango permitido';
  END IF;

  IF EXISTS (
    SELECT 1
    FROM public.cierres_diarios
    WHERE supervisor_id = v_usuario
      AND fecha_merma = p_fecha_merma
  ) THEN
    RAISE EXCEPTION 'Esta jornada ya está cerrada';
  END IF;

  SELECT count(*)
  INTO v_movimientos
  FROM public.movimientos_merma
  WHERE supervisor_id = v_usuario
    AND fecha_merma = p_fecha_merma
    AND es_prueba = false;

  IF v_movimientos = 0 THEN
    RAISE EXCEPTION
      'No hay movimientos operativos para cerrar';
  END IF;

  INSERT INTO public.cierres_diarios (
    supervisor_id,
    fecha_merma
  )
  VALUES (
    v_usuario,
    p_fecha_merma
  )
  RETURNING id INTO v_cierre_id;

  RETURN v_cierre_id;

EXCEPTION
  WHEN unique_violation THEN
    RAISE EXCEPTION
      'Esta jornada ya tiene un cierre registrado';
END;
$function$;

-- Verificación: debe devolver true.
select pg_get_functiondef('public.confirmar_cierre_diario(date)'::regprocedure) like '%''preempaque''%' as preempaque_puede_cerrar;

-- ---------- REVERTIR ----------
-- Volver a correr la misma función con la línea original:
--      AND rol IN ('supervisor', 'administrador')
