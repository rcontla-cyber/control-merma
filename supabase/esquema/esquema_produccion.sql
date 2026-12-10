-- =====================================================================
-- Control de Merma · Esquema de la base de datos (estructura, sin datos)
-- Copia de producción (xckcaakvfwfksqbtkcpy) tomada el 2026-12-10.
-- Sirve para crear el ambiente de pruebas y como respaldo del diseño.
-- No contiene capturas, usuarios, PIN ni secretos.
-- =====================================================================

create extension if not exists pgcrypto with schema extensions;

-- ---------------------------------------------------------------------
-- Tablas
-- ---------------------------------------------------------------------
CREATE TABLE public.accesos_pin (
  usuario_id uuid NOT NULL,
  pin_hash text NOT NULL,
  requiere_cambio boolean DEFAULT true NOT NULL,
  fallos integer DEFAULT 0 NOT NULL,
  bloqueado_hasta timestamp with time zone,
  actualizado_en timestamp with time zone DEFAULT now() NOT NULL,
  actualizado_por uuid,
  CONSTRAINT accesos_pin_pkey PRIMARY KEY (usuario_id),
  CONSTRAINT accesos_pin_fallos_check CHECK ((fallos >= 0))
);
CREATE TABLE public.areas_merma (
  id text NOT NULL,
  nombre text NOT NULL,
  activo boolean DEFAULT true NOT NULL,
  creado_en timestamp with time zone DEFAULT now() NOT NULL,
  CONSTRAINT areas_merma_nombre_key UNIQUE (nombre),
  CONSTRAINT areas_merma_pkey PRIMARY KEY (id),
  CONSTRAINT areas_merma_id_check CHECK ((id ~ '^A[0-9]{2}$'::text)),
  CONSTRAINT areas_merma_nombre_check CHECK (((length(btrim(nombre)) >= 2) AND (length(btrim(nombre)) <= 100)))
);
CREATE TABLE public.auditoria (
  id bigint GENERATED ALWAYS AS IDENTITY NOT NULL,
  entidad text NOT NULL,
  entidad_id text NOT NULL,
  accion text NOT NULL,
  actor_id uuid,
  antes jsonb,
  despues jsonb,
  creado_en timestamp with time zone DEFAULT now() NOT NULL,
  CONSTRAINT auditoria_pkey PRIMARY KEY (id)
);
CREATE TABLE public.auditoria_pines (
  id bigint GENERATED ALWAYS AS IDENTITY NOT NULL,
  usuario_id uuid NOT NULL,
  realizado_por uuid,
  operacion text NOT NULL,
  motivo text,
  fecha timestamp with time zone DEFAULT now() NOT NULL,
  CONSTRAINT auditoria_pines_pkey PRIMARY KEY (id),
  CONSTRAINT auditoria_pines_operacion_check CHECK ((operacion = ANY (ARRAY['pin_inicial'::text, 'restablecimiento_admin'::text, 'cambio_usuario'::text, 'pin_temporal_generado'::text, 'pin_temporal_consumido'::text, 'bloqueo_intentos'::text])))
);
CREATE TABLE public.cierres_diarios (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  supervisor_id uuid NOT NULL,
  fecha_merma date NOT NULL,
  confirmado_en timestamp with time zone DEFAULT now() NOT NULL,
  CONSTRAINT cierres_diarios_supervisor_id_fecha_merma_key UNIQUE (supervisor_id, fecha_merma),
  CONSTRAINT cierres_diarios_pkey PRIMARY KEY (id)
);
CREATE TABLE public.cultivo_materiales (
  cultivo_id text NOT NULL,
  material_codigo text NOT NULL,
  autorizado boolean DEFAULT false NOT NULL,
  actualizado_en timestamp with time zone DEFAULT now() NOT NULL,
  CONSTRAINT cultivo_materiales_pkey PRIMARY KEY (cultivo_id, material_codigo)
);
CREATE TABLE public.cultivos (
  id text NOT NULL,
  nombre text NOT NULL,
  activo boolean DEFAULT true NOT NULL,
  creado_en timestamp with time zone DEFAULT now() NOT NULL,
  CONSTRAINT cultivos_nombre_key UNIQUE (nombre),
  CONSTRAINT cultivos_pkey PRIMARY KEY (id),
  CONSTRAINT cultivos_id_check CHECK ((id ~ '^C[0-9]{2}$'::text))
);
CREATE TABLE public.limites_acceso_pin (
  clave text NOT NULL,
  ventana_inicio timestamp with time zone DEFAULT now() NOT NULL,
  intentos integer DEFAULT 0 NOT NULL,
  bloqueado_hasta timestamp with time zone,
  CONSTRAINT limites_acceso_pin_pkey PRIMARY KEY (clave),
  CONSTRAINT limites_acceso_pin_clave_check CHECK ((clave ~ '^[0-9a-f]{64}$'::text))
);
CREATE TABLE public.materiales (
  codigo text NOT NULL,
  nombre text NOT NULL,
  unidad text NOT NULL,
  activo boolean DEFAULT true NOT NULL,
  creado_en timestamp with time zone DEFAULT now() NOT NULL,
  CONSTRAINT materiales_pkey PRIMARY KEY (codigo),
  CONSTRAINT materiales_codigo_check CHECK ((length(btrim(codigo)) > 0)),
  CONSTRAINT materiales_nombre_check CHECK ((length(btrim(nombre)) > 0)),
  CONSTRAINT materiales_unidad_check CHECK ((unidad = ANY (ARRAY['PZA'::text, 'MILL'::text, 'MTS'::text, 'KGS'::text])))
);
CREATE TABLE public.motivos_merma (
  id integer GENERATED ALWAYS AS IDENTITY NOT NULL,
  descripcion text NOT NULL,
  justificada boolean NOT NULL,
  activo boolean DEFAULT true NOT NULL,
  creado_en timestamp with time zone DEFAULT now() NOT NULL,
  CONSTRAINT motivos_merma_pkey PRIMARY KEY (id)
);
CREATE TABLE public.movimientos_merma (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  supervisor_id uuid NOT NULL,
  cultivo_id text,
  material_codigo text NOT NULL,
  motivo_id integer NOT NULL,
  fecha_merma date NOT NULL,
  cantidad integer NOT NULL,
  material_nombre text NOT NULL,
  unidad text NOT NULL,
  motivo_descripcion text NOT NULL,
  justificada boolean NOT NULL,
  capturado_en timestamp with time zone NOT NULL,
  recibido_en timestamp with time zone DEFAULT now() NOT NULL,
  posterior_al_cierre boolean DEFAULT false NOT NULL,
  creado_en timestamp with time zone DEFAULT now() NOT NULL,
  es_prueba boolean DEFAULT false NOT NULL,
  captura_cliente_id uuid,
  area_id text,
  CONSTRAINT movimientos_merma_pkey PRIMARY KEY (id),
  CONSTRAINT movimientos_merma_cantidad_check CHECK ((cantidad > 0)),
  CONSTRAINT movimientos_origen_exclusivo_v1 CHECK ((((cultivo_id IS NOT NULL) AND (area_id IS NULL)) OR ((cultivo_id IS NULL) AND (area_id IS NOT NULL))))
);
CREATE TABLE public.perfiles (
  id uuid NOT NULL,
  nombre text NOT NULL,
  rol text NOT NULL,
  activo boolean DEFAULT true NOT NULL,
  creado_en timestamp with time zone DEFAULT now() NOT NULL,
  CONSTRAINT perfiles_pkey PRIMARY KEY (id),
  CONSTRAINT perfiles_rol_check CHECK ((rol = ANY (ARRAY['supervisor'::text, 'preempaque'::text, 'administrador'::text])))
);
CREATE TABLE public.solicitudes_correccion (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  movimiento_id uuid NOT NULL,
  solicitado_por uuid NOT NULL,
  propuesta jsonb NOT NULL,
  motivo text NOT NULL,
  estado text DEFAULT 'pendiente'::text NOT NULL,
  resuelto_por uuid,
  creado_en timestamp with time zone DEFAULT now() NOT NULL,
  resuelto_en timestamp with time zone,
  CONSTRAINT solicitudes_correccion_pkey PRIMARY KEY (id),
  CONSTRAINT solicitudes_correccion_estado_check CHECK ((estado = ANY (ARRAY['pendiente'::text, 'aprobada'::text, 'rechazada'::text])))
);
CREATE TABLE public.tickets_cambio_pin (
  ticket_hash text NOT NULL,
  usuario_id uuid NOT NULL,
  vence_en timestamp with time zone NOT NULL,
  creado_en timestamp with time zone DEFAULT now() NOT NULL,
  CONSTRAINT tickets_cambio_pin_pkey PRIMARY KEY (ticket_hash),
  CONSTRAINT tickets_cambio_pin_ticket_hash_check CHECK ((ticket_hash ~ '^[0-9a-f]{64}$'::text))
);
CREATE TABLE public.usuario_areas (
  usuario_id uuid NOT NULL,
  area_id text NOT NULL,
  CONSTRAINT usuario_areas_pkey PRIMARY KEY (usuario_id, area_id)
);
CREATE TABLE public.usuario_cultivos (
  usuario_id uuid NOT NULL,
  cultivo_id text NOT NULL,
  CONSTRAINT usuario_cultivos_pkey PRIMARY KEY (usuario_id, cultivo_id)
);

-- ---------------------------------------------------------------------
-- Llaves foráneas
-- ---------------------------------------------------------------------
ALTER TABLE ONLY public.accesos_pin ADD CONSTRAINT accesos_pin_actualizado_por_fkey FOREIGN KEY (actualizado_por) REFERENCES public.perfiles(id);
ALTER TABLE ONLY public.accesos_pin ADD CONSTRAINT accesos_pin_usuario_id_fkey FOREIGN KEY (usuario_id) REFERENCES public.perfiles(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.auditoria ADD CONSTRAINT auditoria_actor_id_fkey FOREIGN KEY (actor_id) REFERENCES public.perfiles(id);
ALTER TABLE ONLY public.auditoria_pines ADD CONSTRAINT auditoria_pines_realizado_por_fkey FOREIGN KEY (realizado_por) REFERENCES public.perfiles(id);
ALTER TABLE ONLY public.auditoria_pines ADD CONSTRAINT auditoria_pines_usuario_id_fkey FOREIGN KEY (usuario_id) REFERENCES public.perfiles(id);
ALTER TABLE ONLY public.cierres_diarios ADD CONSTRAINT cierres_diarios_supervisor_id_fkey FOREIGN KEY (supervisor_id) REFERENCES public.perfiles(id);
ALTER TABLE ONLY public.cultivo_materiales ADD CONSTRAINT cultivo_materiales_cultivo_id_fkey FOREIGN KEY (cultivo_id) REFERENCES public.cultivos(id);
ALTER TABLE ONLY public.cultivo_materiales ADD CONSTRAINT cultivo_materiales_material_codigo_fkey FOREIGN KEY (material_codigo) REFERENCES public.materiales(codigo);
ALTER TABLE ONLY public.movimientos_merma ADD CONSTRAINT movimientos_merma_area_id_fkey FOREIGN KEY (area_id) REFERENCES public.areas_merma(id);
ALTER TABLE ONLY public.movimientos_merma ADD CONSTRAINT movimientos_merma_cultivo_id_fkey FOREIGN KEY (cultivo_id) REFERENCES public.cultivos(id);
ALTER TABLE ONLY public.movimientos_merma ADD CONSTRAINT movimientos_merma_material_codigo_fkey FOREIGN KEY (material_codigo) REFERENCES public.materiales(codigo);
ALTER TABLE ONLY public.movimientos_merma ADD CONSTRAINT movimientos_merma_motivo_id_fkey FOREIGN KEY (motivo_id) REFERENCES public.motivos_merma(id);
ALTER TABLE ONLY public.movimientos_merma ADD CONSTRAINT movimientos_merma_supervisor_id_fkey FOREIGN KEY (supervisor_id) REFERENCES public.perfiles(id);
ALTER TABLE ONLY public.perfiles ADD CONSTRAINT perfiles_id_fkey FOREIGN KEY (id) REFERENCES auth.users(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.solicitudes_correccion ADD CONSTRAINT solicitudes_correccion_movimiento_id_fkey FOREIGN KEY (movimiento_id) REFERENCES public.movimientos_merma(id);
ALTER TABLE ONLY public.solicitudes_correccion ADD CONSTRAINT solicitudes_correccion_resuelto_por_fkey FOREIGN KEY (resuelto_por) REFERENCES public.perfiles(id);
ALTER TABLE ONLY public.solicitudes_correccion ADD CONSTRAINT solicitudes_correccion_solicitado_por_fkey FOREIGN KEY (solicitado_por) REFERENCES public.perfiles(id);
ALTER TABLE ONLY public.tickets_cambio_pin ADD CONSTRAINT tickets_cambio_pin_usuario_id_fkey FOREIGN KEY (usuario_id) REFERENCES public.perfiles(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.usuario_areas ADD CONSTRAINT usuario_areas_area_id_fkey FOREIGN KEY (area_id) REFERENCES public.areas_merma(id);
ALTER TABLE ONLY public.usuario_areas ADD CONSTRAINT usuario_areas_usuario_id_fkey FOREIGN KEY (usuario_id) REFERENCES public.perfiles(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.usuario_cultivos ADD CONSTRAINT usuario_cultivos_cultivo_id_fkey FOREIGN KEY (cultivo_id) REFERENCES public.cultivos(id);
ALTER TABLE ONLY public.usuario_cultivos ADD CONSTRAINT usuario_cultivos_usuario_id_fkey FOREIGN KEY (usuario_id) REFERENCES public.perfiles(id) ON DELETE CASCADE;

-- ---------------------------------------------------------------------
-- Índices
-- ---------------------------------------------------------------------
CREATE INDEX accesos_pin_bloqueo_idx ON public.accesos_pin USING btree (bloqueado_hasta);
CREATE INDEX auditoria_pines_usuario_fecha_idx ON public.auditoria_pines USING btree (usuario_id, fecha DESC);
CREATE UNIQUE INDEX motivos_descripcion_unica ON public.motivos_merma USING btree (lower(btrim(descripcion)));
CREATE INDEX movimientos_area_fecha_idx ON public.movimientos_merma USING btree (area_id, fecha_merma);
CREATE INDEX movimientos_fecha_idx ON public.movimientos_merma USING btree (fecha_merma, cultivo_id);
CREATE UNIQUE INDEX movimientos_merma_captura_cliente_uidx ON public.movimientos_merma USING btree (supervisor_id, captura_cliente_id);
CREATE INDEX movimientos_supervisor_idx ON public.movimientos_merma USING btree (supervisor_id, fecha_merma);
CREATE INDEX tickets_cambio_pin_vence_idx ON public.tickets_cambio_pin USING btree (vence_en);

-- ---------------------------------------------------------------------
-- Funciones
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.mi_rol()
 RETURNS text
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$ select rol from public.perfiles where id = auth.uid() and activo $function$
;

CREATE OR REPLACE FUNCTION public.tengo_cultivo(p_cultivo text)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$ select exists(select 1 from public.usuario_cultivos where usuario_id=auth.uid() and cultivo_id=p_cultivo) $function$
;

CREATE OR REPLACE FUNCTION public._asignar_pin_servidor(p_usuario uuid, p_digest text, p_actor uuid, p_operacion text, p_motivo text DEFAULT NULL::text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_rol text; v_activo boolean;
begin
 if p_digest !~ '^[0-9a-f]{64}$' then raise exception 'Digest inválido'; end if;
 if p_operacion not in ('pin_inicial','restablecimiento_admin','cambio_usuario') then raise exception 'Operación inválida'; end if;
 select rol,activo into v_rol,v_activo from public.perfiles where id=p_usuario;
 if not found or not v_activo or v_rol='administrador' then raise exception 'Usuario no elegible para PIN'; end if;
 if p_operacion in ('pin_inicial','restablecimiento_admin') then
   if not exists(select 1 from public.perfiles where id=p_actor and activo=true and rol='administrador') then
      raise exception 'Administrador no autorizado';
   end if;
 elsif p_actor is distinct from p_usuario then raise exception 'Actor inválido'; end if;
 insert into public.accesos_pin(usuario_id,pin_hash,requiere_cambio,fallos,bloqueado_hasta,actualizado_en,actualizado_por)
 values(p_usuario,extensions.crypt(p_digest,extensions.gen_salt('bf',12)),p_operacion <> 'cambio_usuario',0,null,now(),p_actor)
 on conflict(usuario_id) do update set pin_hash=excluded.pin_hash, requiere_cambio=excluded.requiere_cambio,
 fallos=0,bloqueado_hasta=null, actualizado_en=now(), actualizado_por=p_actor;
 insert into public.auditoria_pines(usuario_id,realizado_por,operacion,motivo)
 values(p_usuario,p_actor,p_operacion,left(coalesce(p_motivo,''),300));
end $function$
;

CREATE OR REPLACE FUNCTION public._consumir_ticket_pin(p_usuario uuid, p_hash text)
 RETURNS boolean
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_count int;
begin
  if p_hash !~ '^[0-9a-f]{64}$' then return false; end if;
  delete from public.tickets_cambio_pin
   where ticket_hash=p_hash and usuario_id=p_usuario and vence_en>now();
  get diagnostics v_count=row_count;
  return v_count=1;
end $function$
;

CREATE OR REPLACE FUNCTION public._emitir_ticket_pin(p_usuario uuid, p_hash text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  if p_hash !~ '^[0-9a-f]{64}$' then raise exception 'Ticket inválido'; end if;
  if not exists(select 1 from public.accesos_pin a join public.perfiles p on p.id=a.usuario_id
     where a.usuario_id=p_usuario and p.activo and a.requiere_cambio) then
    raise exception 'Ticket no autorizado';
  end if;
  delete from public.tickets_cambio_pin where usuario_id=p_usuario or vence_en<now();
  insert into public.tickets_cambio_pin(ticket_hash,usuario_id,vence_en)
    values(p_hash,p_usuario,now()+interval '5 minutes');
end $function$
;

CREATE OR REPLACE FUNCTION public._limitar_acceso_pin(p_clave text)
 RETURNS boolean
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_contador integer; v_bloqueo timestamptz;
begin
 if p_clave !~ '^[0-9a-f]{64}$' then return false; end if;
 insert into public.limites_acceso_pin(clave,intentos) values(p_clave,0)
 on conflict (clave) do nothing;
 select intentos,bloqueado_hasta into v_contador,v_bloqueo
 from public.limites_acceso_pin where clave=p_clave for update;
 if v_bloqueo>now() then return false; end if;
 update public.limites_acceso_pin set
 ventana_inicio = case when ventana_inicio < now()-interval '15 minutes' then now() else ventana_inicio end,
 intentos = case when ventana_inicio < now()-interval '15 minutes' then 1 else intentos+1 end,
 bloqueado_hasta = case
   when ventana_inicio < now()-interval '15 minutes' then null
   when intentos+1 >= 20 then now()+interval '15 minutes'
   else null end
 where clave=p_clave;
 return true;
end $function$
;

CREATE OR REPLACE FUNCTION public._sesion_pin_vigente(p_usuario uuid, p_sesion uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  SELECT EXISTS (
    SELECT 1 FROM auth.sessions AS s
    JOIN public.perfiles AS p ON p.id = s.user_id
    WHERE s.id = p_sesion
      AND s.user_id = p_usuario
      AND p.id = p_usuario
      AND p.activo = true
  );
$function$
;

CREATE OR REPLACE FUNCTION public._validar_sesion_escritura_merma()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_uid uuid := auth.uid();
  v_sid uuid;
  v_sesion_creada timestamptz;
  v_pin_actualizado timestamptz;
  v_rol text;
  v_es_activo boolean;
BEGIN
  -- No modificar lógica para operaciones internas del servicio (sin usuario final).
  -- No conceder EXECUTE directo de esta función a usuarios de la API.
  IF v_uid IS NULL THEN
    IF current_setting('request.jwt.claim.role', true) = 'service_role' THEN
      RETURN CASE WHEN TG_OP = 'DELETE' THEN OLD ELSE NEW END;
    END IF;
    RAISE EXCEPTION 'Sesión requerida para modificar registros';
  END IF;

  SELECT rol, activo INTO v_rol, v_es_activo
  FROM public.perfiles WHERE id = v_uid;
  IF NOT FOUND OR NOT COALESCE(v_es_activo, false) THEN
    RAISE EXCEPTION 'Cuenta sin autorización';
  END IF;

  -- La sesión debe seguir registrada en Supabase Auth.
  BEGIN
    v_sid := NULLIF(auth.jwt() ->> 'session_id','')::uuid;
  EXCEPTION WHEN invalid_text_representation THEN
    RAISE EXCEPTION 'Identificador de sesión inválido';
  END;
  IF v_sid IS NULL THEN
    RAISE EXCEPTION 'Falta identificador de sesión';
  END IF;

  SELECT s.created_at INTO v_sesion_creada
  FROM auth.sessions s
  WHERE s.id = v_sid AND s.user_id = v_uid;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Sesión cerrada o revocada; inicia sesión de nuevo';
  END IF;

  -- En los usuarios con PIN, un restablecimiento/cambio invalida
  -- las sesiones creadas antes de la actualización del PIN.
  IF v_rol <> 'administrador' THEN
    SELECT ap.actualizado_en INTO v_pin_actualizado
    FROM public.accesos_pin ap WHERE ap.usuario_id = v_uid;
    IF v_pin_actualizado IS NOT NULL AND v_sesion_creada < v_pin_actualizado THEN
      RAISE EXCEPTION 'PIN restablecido: debes iniciar sesión nuevamente';
    END IF;
  END IF;

  RETURN CASE WHEN TG_OP = 'DELETE' THEN OLD ELSE NEW END;
END;
$function$
;

CREATE OR REPLACE FUNCTION public._verificar_pin_servidor(p_correo text, p_digest text)
 RETURNS TABLE(usuario_id uuid, valido boolean, requiere_cambio boolean)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_usuario uuid; v_reg public.accesos_pin%rowtype;
        v_rol text; v_activo boolean; v_ok boolean; v_fallos integer;
begin
 if p_digest !~ '^[0-9a-f]{64}$' then return; end if;
 select u.id into v_usuario from auth.users u where lower(u.email)=lower(trim(p_correo)) limit 1;
 if v_usuario is null then return; end if;
 perform pg_advisory_xact_lock(hashtext(v_usuario::text));
 select p.rol,p.activo into v_rol,v_activo from public.perfiles p where p.id=v_usuario;
 if not found or not v_activo or v_rol='administrador' then return; end if;
 select * into v_reg from public.accesos_pin a where a.usuario_id=v_usuario for update;
 if not found then return; end if;
 if v_reg.bloqueado_hasta is not null and v_reg.bloqueado_hasta>now() then return; end if;
 if v_reg.bloqueado_hasta is not null and v_reg.bloqueado_hasta<=now() then
   update public.accesos_pin set fallos=0,bloqueado_hasta=null where accesos_pin.usuario_id=v_usuario;
   v_reg.fallos:=0;
 end if;
 v_ok := v_reg.pin_hash = extensions.crypt(p_digest,v_reg.pin_hash);
 if not v_ok then
   v_fallos:=v_reg.fallos+1;
   update public.accesos_pin set fallos=v_fallos,
     bloqueado_hasta=case when v_fallos>=5 then now()+interval '15 minutes' else null end
   where accesos_pin.usuario_id=v_usuario;
   if v_fallos>=5 then
     insert into public.auditoria_pines(usuario_id,operacion,motivo)
     values(v_usuario,'bloqueo_intentos','Cinco PIN incorrectos');
   end if;
   return;
 end if;
 update public.accesos_pin set fallos=0,bloqueado_hasta=null where accesos_pin.usuario_id=v_usuario;
 return query select v_usuario,true,v_reg.requiere_cambio;
end $function$
;

CREATE OR REPLACE FUNCTION public.administrar_origen_merma(p_tipo text, p_accion text, p_id text DEFAULT NULL::text, p_nombre text DEFAULT NULL::text)
 RETURNS TABLE(id text, nombre text, activo boolean)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE v_id text; v_nombre text;
BEGIN
 IF NOT EXISTS(SELECT 1 FROM public.perfiles p WHERE p.id=auth.uid() AND p.activo AND p.rol='administrador')
 THEN RAISE EXCEPTION 'Solo administradores activos'; END IF;
 IF p_tipo NOT IN ('area','cultivo') OR p_accion NOT IN ('crear','activar','desactivar','renombrar')
 THEN RAISE EXCEPTION 'Operacion no permitida'; END IF;
 IF p_accion='crear' THEN
   v_nombre:=nullif(btrim(p_nombre),'');
   IF v_nombre IS NULL OR length(v_nombre)>100 OR length(v_nombre)<2 THEN RAISE EXCEPTION 'Nombre no valido'; END IF;
   PERFORM pg_advisory_xact_lock(hashtext('control-merma-origen-catalogo'));
   IF p_tipo='area' THEN
     SELECT 'A'||lpad(n::text,2,'0') INTO v_id FROM generate_series(1,99) n
       WHERE NOT EXISTS(SELECT 1 FROM public.areas_merma a WHERE a.id='A'||lpad(n::text,2,'0')) LIMIT 1;
     IF v_id IS NULL THEN RAISE EXCEPTION 'Catalogo de areas lleno'; END IF;
     INSERT INTO public.areas_merma(id,nombre) VALUES(v_id,v_nombre);
     RETURN QUERY SELECT a.id,a.nombre,a.activo FROM public.areas_merma a WHERE a.id=v_id;
   ELSE
     SELECT 'C'||lpad(n::text,2,'0') INTO v_id FROM generate_series(1,99) n
       WHERE NOT EXISTS(SELECT 1 FROM public.cultivos c WHERE c.id='C'||lpad(n::text,2,'0')) LIMIT 1;
     IF v_id IS NULL THEN RAISE EXCEPTION 'Catalogo de cultivos lleno'; END IF;
     INSERT INTO public.cultivos(id,nombre) VALUES(v_id,v_nombre);
     RETURN QUERY SELECT c.id,c.nombre,c.activo FROM public.cultivos c WHERE c.id=v_id;
   END IF;
 ELSE
   IF p_id IS NULL THEN RAISE EXCEPTION 'Identificador obligatorio'; END IF;
   IF p_accion='renombrar' AND (length(btrim(coalesce(p_nombre,''))) NOT BETWEEN 2 AND 100)
   THEN RAISE EXCEPTION 'Nombre no valido'; END IF;
   IF p_tipo='area' THEN
     UPDATE public.areas_merma a SET
       activo=CASE WHEN p_accion='activar' THEN true WHEN p_accion='desactivar' THEN false ELSE a.activo END,
       nombre=CASE WHEN p_accion='renombrar' THEN btrim(p_nombre) ELSE a.nombre END
     WHERE a.id=p_id;
     IF NOT FOUND THEN RAISE EXCEPTION 'Area no encontrada'; END IF;
     RETURN QUERY SELECT a.id,a.nombre,a.activo FROM public.areas_merma a WHERE a.id=p_id;
   ELSE
     UPDATE public.cultivos c SET
       activo=CASE WHEN p_accion='activar' THEN true WHEN p_accion='desactivar' THEN false ELSE c.activo END,
       nombre=CASE WHEN p_accion='renombrar' THEN btrim(p_nombre) ELSE c.nombre END
     WHERE c.id=p_id;
     IF NOT FOUND THEN RAISE EXCEPTION 'Cultivo no encontrado'; END IF;
     RETURN QUERY SELECT c.id,c.nombre,c.activo FROM public.cultivos c WHERE c.id=p_id;
   END IF;
 END IF;
END;
$function$
;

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
$function$
;

CREATE OR REPLACE FUNCTION public.consultar_historial_pines(p_usuario_id uuid DEFAULT NULL::uuid)
 RETURNS TABLE(id bigint, usuario_id uuid, realizado_por uuid, operacion text, motivo text, fecha timestamp with time zone)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
 if auth.uid() is null or not exists(
  select 1 from public.perfiles p where p.id=auth.uid() and p.activo=true and p.rol='administrador'
 ) then raise exception 'Acceso exclusivo de administrador'; end if;
 return query select a.id,a.usuario_id,a.realizado_por,a.operacion,a.motivo,a.fecha
 from public.auditoria_pines a where p_usuario_id is null or a.usuario_id=p_usuario_id
 order by a.fecha desc limit 200;
end $function$
;

CREATE OR REPLACE FUNCTION public.nombres_supervisores_reporte()
 RETURNS TABLE(id uuid, nombre text)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
 IF auth.uid() IS NULL OR NOT EXISTS(
   SELECT 1 FROM public.perfiles p
   WHERE p.id=auth.uid() AND p.activo AND p.rol IN ('preempaque','administrador')
 ) THEN RAISE EXCEPTION 'Acceso denegado'; END IF;
 RETURN QUERY SELECT p.id,p.nombre::text FROM public.perfiles p
 WHERE p.rol IN ('supervisor','administrador','preempaque');
END;
$function$
;

CREATE OR REPLACE FUNCTION public.registrar_merma(p_cultivo_id text, p_material_codigo text, p_motivo_id integer, p_fecha_merma date, p_cantidad integer)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_usuario uuid;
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

  IF NOT EXISTS (
    SELECT 1
    FROM public.perfiles
    WHERE id = v_usuario
      AND activo = true
      AND rol IN ('supervisor', 'administrador')
  ) THEN
    RAISE EXCEPTION 'Usuario sin permiso para capturar';
  END IF;

  IF NOT EXISTS (
    SELECT 1
    FROM public.cultivos
    WHERE id = p_cultivo_id
  ) THEN
    RAISE EXCEPTION 'Cultivo no válido';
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
$function$
;

CREATE OR REPLACE FUNCTION public.registrar_merma_area_segura(p_captura_cliente_id uuid, p_area_id text, p_material_codigo text, p_motivo_id integer, p_fecha_merma date, p_cantidad integer)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE v_uid uuid := auth.uid(); v_role text; v_existing public.movimientos_merma%ROWTYPE;
        v_m public.materiales%ROWTYPE; v_r public.motivos_merma%ROWTYPE;
        v_id uuid; v_cerrada boolean;
BEGIN
 IF v_uid IS NULL THEN RAISE EXCEPTION 'Sesion requerida'; END IF;
 IF p_captura_cliente_id IS NULL OR p_area_id IS NULL OR p_material_codigo IS NULL OR p_motivo_id IS NULL
    OR p_fecha_merma IS NULL OR p_cantidad IS NULL OR p_cantidad<=0
 THEN RAISE EXCEPTION 'Datos incompletos o invalidos'; END IF;
 SELECT p.rol INTO v_role FROM public.perfiles p WHERE p.id=v_uid AND p.activo;
 IF v_role NOT IN ('supervisor','preempaque','administrador') OR v_role IS NULL
 THEN RAISE EXCEPTION 'Usuario no autorizado'; END IF;
 PERFORM pg_advisory_xact_lock(hashtext(v_uid::text||'/'||p_captura_cliente_id::text));
 SELECT * INTO v_existing FROM public.movimientos_merma
 WHERE supervisor_id=v_uid AND captura_cliente_id=p_captura_cliente_id;
 IF FOUND THEN
   IF v_existing.area_id IS DISTINCT FROM p_area_id
      OR v_existing.cultivo_id IS NOT NULL
      OR v_existing.material_codigo IS DISTINCT FROM p_material_codigo
      OR v_existing.motivo_id IS DISTINCT FROM p_motivo_id
      OR v_existing.fecha_merma IS DISTINCT FROM p_fecha_merma
      OR v_existing.cantidad IS DISTINCT FROM p_cantidad
   THEN RAISE EXCEPTION 'Identificador de captura reutilizado con datos distintos'; END IF;
   RETURN v_existing.id;
 END IF;
 IF p_fecha_merma < (now() AT TIME ZONE 'America/Mazatlan')::date - 7
    OR p_fecha_merma > (now() AT TIME ZONE 'America/Mazatlan')::date
 THEN RAISE EXCEPTION 'Fecha fuera de rango'; END IF;
 IF NOT EXISTS(SELECT 1 FROM public.areas_merma a WHERE a.id=p_area_id AND a.activo)
 THEN RAISE EXCEPTION 'Area no disponible'; END IF;
 IF v_role <> 'administrador' AND NOT EXISTS(
    SELECT 1 FROM public.usuario_areas ua WHERE ua.usuario_id=v_uid AND ua.area_id=p_area_id)
 THEN RAISE EXCEPTION 'Area no autorizada para esta cuenta'; END IF;
 SELECT * INTO v_m FROM public.materiales WHERE codigo=p_material_codigo AND activo;
 IF NOT FOUND THEN RAISE EXCEPTION 'Material no disponible'; END IF;
 SELECT * INTO v_r FROM public.motivos_merma WHERE id=p_motivo_id AND activo;
 IF NOT FOUND THEN RAISE EXCEPTION 'Motivo no disponible'; END IF;
 SELECT EXISTS(SELECT 1 FROM public.cierres_diarios c WHERE c.supervisor_id=v_uid AND c.fecha_merma=p_fecha_merma)
 INTO v_cerrada;
 INSERT INTO public.movimientos_merma(
   supervisor_id,cultivo_id,area_id,material_codigo,motivo_id,fecha_merma,cantidad,
   material_nombre,unidad,motivo_descripcion,justificada,capturado_en,recibido_en,
   posterior_al_cierre,es_prueba,captura_cliente_id
 ) VALUES (
   v_uid,NULL,p_area_id,p_material_codigo,p_motivo_id,p_fecha_merma,p_cantidad,
   v_m.nombre,v_m.unidad,v_r.descripcion,v_r.justificada,now(),now(),
   v_cerrada,false,p_captura_cliente_id
 ) RETURNING id INTO v_id;
 RETURN v_id;
END;
$function$
;

CREATE OR REPLACE FUNCTION public.registrar_merma_segura(p_captura_cliente_id uuid, p_cultivo_id text, p_material_codigo text, p_motivo_id integer, p_fecha_merma date, p_cantidad integer)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_usuario uuid;
  v_existente public.movimientos_merma%ROWTYPE;
  v_movimiento_id uuid;
BEGIN
  -- 1. Identificar al usuario autenticado.
  v_usuario := auth.uid();

  IF v_usuario IS NULL THEN
    RAISE EXCEPTION 'Debes iniciar sesión';
  END IF;

  -- 2. Verificar que conserve acceso operativo.
  IF NOT EXISTS (
    SELECT 1
    FROM public.perfiles
    WHERE id = v_usuario
      AND activo = true
      AND rol IN ('supervisor', 'administrador')
  ) THEN
    RAISE EXCEPTION 'Usuario no autorizado';
  END IF;

  -- 3. Exigir un identificador de captura.
  IF p_captura_cliente_id IS NULL THEN
    RAISE EXCEPTION
      'Falta el identificador de captura';
  END IF;

  -- 4. Serializar envíos simultáneos de la misma captura.
  PERFORM pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended(
      v_usuario::text || ':' ||
      p_captura_cliente_id::text,
      0
    )
  );

  -- 5. Buscar si la captura ya fue registrada.
  SELECT *
  INTO v_existente
  FROM public.movimientos_merma
  WHERE supervisor_id = v_usuario
    AND captura_cliente_id = p_captura_cliente_id;

  IF FOUND THEN

    -- Un mismo identificador no puede representar
    -- movimientos con datos diferentes.
    IF v_existente.cultivo_id
         IS DISTINCT FROM p_cultivo_id
       OR v_existente.material_codigo
         IS DISTINCT FROM p_material_codigo
       OR v_existente.motivo_id
         IS DISTINCT FROM p_motivo_id
       OR v_existente.fecha_merma
         IS DISTINCT FROM p_fecha_merma
       OR v_existente.cantidad
         IS DISTINCT FROM p_cantidad
    THEN
      RAISE EXCEPTION
        'ID de captura reutilizado con datos diferentes';
    END IF;

    -- Ya existía: devolver el ID sin insertar otra vez.
    RETURN v_existente.id;
  END IF;

  -- 6. Utilizar la función de captura ya probada.
  v_movimiento_id := public.registrar_merma(
    p_cultivo_id,
    p_material_codigo,
    p_motivo_id,
    p_fecha_merma,
    p_cantidad
  );

  -- 7. Asociar el identificador del celular.
  UPDATE public.movimientos_merma
  SET captura_cliente_id = p_captura_cliente_id
  WHERE id = v_movimiento_id
    AND supervisor_id = v_usuario;

  IF NOT FOUND THEN
    RAISE EXCEPTION
      'No fue posible vincular la captura';
  END IF;

  RETURN v_movimiento_id;
END;
$function$
;

-- ---------------------------------------------------------------------
-- Triggers
-- ---------------------------------------------------------------------
CREATE TRIGGER tr_cierre_sesion_vigente BEFORE INSERT OR DELETE OR UPDATE ON public.cierres_diarios FOR EACH ROW EXECUTE FUNCTION public._validar_sesion_escritura_merma();
CREATE TRIGGER tr_merma_sesion_vigente BEFORE INSERT OR DELETE OR UPDATE ON public.movimientos_merma FOR EACH ROW EXECUTE FUNCTION public._validar_sesion_escritura_merma();

-- ---------------------------------------------------------------------
-- Seguridad por filas (RLS) y políticas
-- ---------------------------------------------------------------------
ALTER TABLE public.accesos_pin ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.areas_merma ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.auditoria ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.auditoria_pines ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.cierres_diarios ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.cultivo_materiales ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.cultivos ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.limites_acceso_pin ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.materiales ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.motivos_merma ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.movimientos_merma ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.perfiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.solicitudes_correccion ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.tickets_cambio_pin ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.usuario_areas ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.usuario_cultivos ENABLE ROW LEVEL SECURITY;

CREATE POLICY areas_leer_v1 ON public.areas_merma AS PERMISSIVE FOR SELECT TO authenticated USING ((public.mi_rol() IS NOT NULL));
CREATE POLICY auditoria_leer ON public.auditoria AS PERMISSIVE FOR SELECT TO authenticated USING ((public.mi_rol() = 'administrador'::text));
CREATE POLICY cierres_leer ON public.cierres_diarios AS PERMISSIVE FOR SELECT TO authenticated USING (((supervisor_id = auth.uid()) OR (public.mi_rol() = ANY (ARRAY['preempaque'::text, 'administrador'::text]))));
CREATE POLICY asignaciones_leer ON public.cultivo_materiales AS PERMISSIVE FOR SELECT TO authenticated USING ((public.mi_rol() IS NOT NULL));
CREATE POLICY cultivos_leer ON public.cultivos AS PERMISSIVE FOR SELECT TO authenticated USING ((public.mi_rol() IS NOT NULL));
CREATE POLICY materiales_leer ON public.materiales AS PERMISSIVE FOR SELECT TO authenticated USING ((public.mi_rol() IS NOT NULL));
CREATE POLICY motivos_leer ON public.motivos_merma AS PERMISSIVE FOR SELECT TO authenticated USING ((public.mi_rol() IS NOT NULL));
CREATE POLICY movimientos_leer ON public.movimientos_merma AS PERMISSIVE FOR SELECT TO authenticated USING (((supervisor_id = auth.uid()) OR (public.mi_rol() = ANY (ARRAY['preempaque'::text, 'administrador'::text]))));
CREATE POLICY perfiles_leer ON public.perfiles AS PERMISSIVE FOR SELECT TO authenticated USING (((id = auth.uid()) OR (public.mi_rol() = 'administrador'::text)));
CREATE POLICY correcciones_leer ON public.solicitudes_correccion AS PERMISSIVE FOR SELECT TO authenticated USING (((solicitado_por = auth.uid()) OR (public.mi_rol() = 'administrador'::text)));
CREATE POLICY usuario_areas_leer_v1 ON public.usuario_areas AS PERMISSIVE FOR SELECT TO authenticated USING (((usuario_id = auth.uid()) OR (public.mi_rol() = 'administrador'::text)));
CREATE POLICY permisos_leer ON public.usuario_cultivos AS PERMISSIVE FOR SELECT TO authenticated USING (((usuario_id = auth.uid()) OR (public.mi_rol() = 'administrador'::text)));

-- ---------------------------------------------------------------------
-- Permisos de tablas (iguales a producción)
-- ---------------------------------------------------------------------
REVOKE ALL ON ALL TABLES IN SCHEMA public FROM anon, authenticated;
GRANT SELECT, TRUNCATE, REFERENCES, TRIGGER, MAINTAIN ON public.areas_merma, public.usuario_areas TO authenticated;
GRANT SELECT, TRUNCATE, REFERENCES, TRIGGER, MAINTAIN ON public.auditoria, public.cultivo_materiales, public.cultivos, public.materiales, public.motivos_merma, public.solicitudes_correccion, public.usuario_cultivos TO anon, authenticated;
GRANT SELECT, TRUNCATE, REFERENCES, TRIGGER, MAINTAIN ON public.cierres_diarios, public.movimientos_merma, public.perfiles TO authenticated;
GRANT TRUNCATE, REFERENCES, TRIGGER, MAINTAIN ON public.cierres_diarios, public.movimientos_merma, public.perfiles TO anon;
GRANT ALL ON ALL TABLES IN SCHEMA public TO service_role;

-- ---------------------------------------------------------------------
-- Permisos de funciones (iguales a producción)
-- ---------------------------------------------------------------------
REVOKE EXECUTE ON ALL FUNCTIONS IN SCHEMA public FROM public, anon, authenticated;
GRANT EXECUTE ON ALL FUNCTIONS IN SCHEMA public TO service_role;
GRANT EXECUTE ON FUNCTION public.administrar_origen_merma(text, text, text, text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.confirmar_cierre_diario(date) TO authenticated;
GRANT EXECUTE ON FUNCTION public.consultar_historial_pines(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.mi_rol() TO authenticated;
GRANT EXECUTE ON FUNCTION public.nombres_supervisores_reporte() TO authenticated;
GRANT EXECUTE ON FUNCTION public.registrar_merma_area_segura(uuid, text, text, integer, date, integer) TO authenticated;
GRANT EXECUTE ON FUNCTION public.registrar_merma_segura(uuid, text, text, integer, date, integer) TO authenticated;
GRANT EXECUTE ON FUNCTION public.tengo_cultivo(text) TO authenticated;
