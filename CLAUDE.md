# Control de Materiales (antes Control de Merma) — Viva Orgánica

Instrucciones para Claude Code. Léelas completas antes de hacer cualquier cambio.

## Qué es esta app

App ya construida y en uso para controlar la merma semanal de materiales de empaque en Viva Orgánica. También incluye el inventario de subalmacén. La usan sobre todo supervisores desde teléfonos Android y iPhone.

- **Responsable operativo del negocio:** Ramon. No es programador: explícale todo en español de México, sencillo y sin tecnicismos.
- **Responsable técnico:** Claude.
- Ramon no quiere volver a explicar el proyecto en cada sesión. Toma el contexto de este archivo.

## Dónde vive cada cosa

| | Producción (oficial) | Pruebas |
|---|---|---|
| Rama de GitHub | `main` | `pruebas` |
| Link | https://control-merma.pages.dev/ | https://pruebas.control-merma.pages.dev |
| Supabase | `xckcaakvfwfksqbtkcpy` | `control-merma-pruebas` (`lzxdklhdtazsrlrrrcgq`) |

- Repositorio: https://github.com/rcontla-cyber/control-merma
- Hosting: Cloudflare Pages. `main` se publica automáticamente a producción. La rama `pruebas` se publica como versión de prueba (Custom branches). Las demás ramas no salen en línea.
- Edge Functions de Supabase: `acceso-pin`, `gestionar-usuarios` y `cartas-material`.

## Flujo de trabajo obligatorio

1. Todo cambio va primero a la rama `pruebas` y al Supabase de pruebas.
2. Ramon revisa el cambio en su teléfono, en el link de pruebas.
3. Solo cuando Ramon lo autoriza de forma explícita, el cambio pasa a `main` (producción).
4. **Nunca toques producción (`main` ni el Supabase oficial) sin autorización.**
5. Al terminar cada cambio, comparte siempre el link de la app (pruebas u oficial, según dónde quedó).
6. Las solicitudes de autorización van con opciones para elegir, no solo como pregunta en texto.

## Forma de trabajar

- Inspecciona primero el código real. No supongas cómo está hecho.
- No reconstruyas la app ni elimines funciones existentes.
- Antes de modificar algo, explica qué archivo y qué función vas a cambiar, y por qué.
- Antes de proponer cualquier SQL o cambio en la base de datos, explica los riesgos.
- Al reportar, distingue entre código **propuesto**, **probado** y **publicado**.

## Roles

- **Supervisor:** entra con nombre + PIN.
- **Preempaque:** entra con correo y contraseña. Captura merma, consulta y descarga el reporte.
- **Administrador:** entra con correo y contraseña, o con nombre + PIN si ya tiene PIN. Solo el administrador principal genera PIN de administradores (incluido el suyo, con "Generar mi PIN"); los administradores aparecen en la lista de nombres solo cuando ya tienen PIN. Solo la cuenta del administrador principal (Ramon) puede crear o modificar administradores. El principal se define en la tabla `administradores_principales` (una por Supabase; la lee solo la Edge Function `gestionar-usuarios`). Si se cambia la función o la pantalla de Usuarios, pasar las tres piezas juntas a la oficial. Puede haber otro administrador solo para manejar usuarios y cultivos.

Hay usuarios con asignación especial (por ejemplo, un supervisor solo para un cultivo o solo para un área). Consulta las asignaciones reales en Supabase, no las supongas.

> Este repositorio es público: no escribas aquí nombres de personas, PINs, contraseñas ni datos internos sensibles.

## Catálogos

- Cultivos: Grape, Pepino Persa, Pepino Europeo, Tomate TOV, Zarzamora.
- Áreas: Preempaque y Postempaque. Un solo turno.
- Catálogo de materiales: **códigos 2026** (desde dic 2026). Solo están activos los materiales de la lista 2026; los demás (incluidos los antiguos `R-` de Riveros) quedan inactivos y solo aparecen en el historial.
- La app muestra y busca solo el código nuevo. La columna `materiales.codigo_anterior` y la tabla `codigos_2026` guardan la equivalencia (uso interno: convertir borradores locales de los teléfonos). No borrarlas.
- `materiales.codigo` es la llave; las tablas que lo usan tienen `on update cascade`, así que cambiar un código mueve su historial.

## Reglas de negocio (no cambiar sin consultar a Ramon)

- La merma es **semanal** (lunes a domingo). Se captura en una sola pantalla y se entrega con "Guardar y entregar semana". Todas las capturas usan la fecha del lunes de esa semana.
- Límite de entrega: **lunes siguiente a las 12:00 pm**. Después cuenta como retardo.
- El servidor acepta fechas hasta 14 días atrás.
- Lo capturado después de entregar la semana es adicional.
- Sin entrega, los movimientos no entran en la descarga oficial de Preempaque.
- Las correcciones después del cierre requieren autorización del administrador.
- Los motivos (~58) no se filtran por material.
- Un material sin asignación válida se bloquea.

## Inventario de subalmacén

- Es una pestaña dentro de la misma app y usa el mismo catálogo. Hay un solo subalmacén.
- Cada supervisor (y Preempaque) hace su propio inventario. No es compartido: el reporte junta lo de todos.
- Inventario cada martes antes de las 10 am (después es retardo). Todos los supervisores activos deben entregar.
- Avisos: Preempaque y el administrador ven quién no ha entregado, y el supervisor recibe un recordatorio.
- Reporte en Excel con el mismo formato que el de merma (hojas Detalle y Resumen). El supervisor que capturó aparece en filas, no como columnas.
- Preempaque puede descargar el reporte, también desde su pestaña Preempaque.

## Solicitud de material

- Pestaña "Solicitud": el supervisor arma la lista (código y cantidad) y la envía por WhatsApp al contacto que él elija.
- Se registra en `solicitudes_material` con la función `registrar_solicitud_material`. El horario lo calcula el servidor con hora de Mazatlán: antes de 10:00 = 1ª a tiempo; de 10:00 a 14:00 = 2ª a tiempo si ya hubo una, si no 1ª por omisión; desde 14:00 = fuera de horario.

## Cartas de material

- Pestaña "Cartas": qué materiales lleva cada producto, búsqueda por material y cálculo por bultos. Solo lectura, para todos los roles.
- Los datos viven en `cartas_material_cache` (un solo renglón). Solo un administrador los actualiza con el botón, que llama a la Edge Function `cartas-material`. El acceso al API está en los secretos `VIVASMART_USUARIO` y `VIVASMART_CLAVE`; nunca en el código. Cada Supabase (pruebas y oficial) tiene los suyos.
- Materiales nuevos: si una carta trae un material que no está activo en el catálogo, el administrador lo ve en Cartas y lo agrega ahí (funciones `cartas_materiales_faltantes` y `agregar_materiales_de_cartas`; queda registro en `auditoria`).
- Dos cartas pueden tener el mismo producto y etiqueta: una es fija y la otra editable (para desviaciones de material). Es correcto, no es un duplicado.

## Pisos en frío (carpeta `pisos/`, temporal)

- Es **otro tablero**, independiente de esta app. Vive solo en la rama `pruebas`: https://pruebas.control-merma.pages.dev/pisos/
- **No pasar la carpeta `pisos/` a `main`.** Al llevar cambios a la oficial, dejarla fuera (junto con esta sección).
- Usa el Supabase de pruebas: Edge Function `pisos-api` y tablas `pisos_*`. No comparte usuarios ni datos con esta app.
- Para quitarlo: borrar la carpeta `pisos/` y esta sección. Los datos siguen en Supabase. Más adelante tendrá su propio link.

## Navegación e indicadores

- Barra inferior: Merma, Solicitud, Inventario, Reportes y Más (Cartas; Indicadores y Usuarios para administradores). Supervisor y Preempaque ven Cartas directo en la barra.
- Reportes: lista de semanas (la más reciente arriba) con tres descargas en Excel: merma, inventario y solicitudes.
- Indicadores (solo administradores): por semana; costo, volumen y frecuencia; merma vs. lo solicitado; cumplimiento de horarios. Los costos viven en `costos_materiales` (solo los leen administradores).

## Diseño

- Estilo claro y limpio con acento salvia. Colores no chillantes.
- Cada supervisor puede elegir su propio color de la app, incluidas opciones oscuras.
- Teclado de PIN con botones redondos.
- Ícono: cajas apiladas con el círculo amarillo de Viva Orgánica.
- Avisos discretos (una campana que se toca para ver el aviso), nunca permanentes. Transiciones suaves.

## Al entregar

- Archivos completos, no fragmentos.
- Explicación corta y sencilla de qué cambió y cómo probarlo en el teléfono.
- El link de la app al final.
