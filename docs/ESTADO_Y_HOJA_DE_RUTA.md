# Banquillo — Documento maestro de proyecto

> Documento vivo de continuidad. Se actualizará al cerrar cada bloque de análisis, implementación y pruebas.
> Última actualización: 14 de diciembre de 2026.
> Estado: Fase 1 parcialmente implementada en main y Supabase; auditoría y validación pendientes.

## 1. Propósito y visión

**Banquillo / El Banquillo del Entrenador** es una plataforma web para gestionar clubes y equipos de fútbol base. Debe servir a distintos clubes, directores deportivos y cuerpos técnicos, no quedar limitada al equipo actual.

Objetivos:
- Aplicación web para móvil y ordenador, escalable y mantenible.
- Cuentas individuales, clubes, equipos y temporadas.
- Roles diferenciados para dirección deportiva y entrenadores.
- Gestión de plantilla, partidos, convocatorias, entrenamientos, asistencia, estadísticas, informes e historial.
- Trabajo compartido entre miembros autorizados y sistema de avisos.
- Seguridad y privacidad adecuadas al tratar datos deportivos de menores.
- Proyecto independiente de Claude, mantenido desde GitHub y Supabase.

## 2. Decisiones funcionales acordadas

### Fase 1 — alcance confirmado

1. Crear estructura de **clubes y equipos**.
2. Incorporar el rol de **director deportivo**, con capacidad de consultar y editar los equipos del club.
3. Permitir al director crear equipos desde su panel.
4. Establecer inicialmente un límite fijo de equipos por club (referencia acordada: 12); sin pagos ni suscripciones en esta fase.
5. Registrar los cambios relevantes, conservando el valor anterior y el nuevo.
6. Añadir una campanita con notificaciones agrupadas para el cuerpo técnico.
7. Vincular el equipo Prebenjamín actual del usuario al club correspondiente, preservando temporada y datos.

### Fuera de Fase 1
- Cobros, planes, suscripciones y pagos automáticos.
- Avisos generados por IA.
- Identidad única de jugador entre temporadas/categorías y ascensos.
- Botón para deshacer cambios.

### Funcionalidades aplazadas — no canceladas
Orden acordado después de Fase 1:
1. Panel de avisos de IA (ej. equipos sin asistencia registrada).
2. Jugadores que suben de categoría, identidad única e historial/estadísticas entre equipos y temporadas.
3. Deshacer cambios del director con resolución de conflictos.

## 3. Infraestructura conocida

- Repositorio: https://github.com/carlosbieravazquez-prog/Banquillo
- Rama principal observada: `main`.
- Web oficial confirmada por el usuario: https://banquilloentrenador.vercel.app/ (no confundir con dominios antiguos).
- Ruta compartida para comprobación: `/#partido-2`.
- Backend: Supabase, proyecto `dsewztxveqgwhyuyyyoq`, región `eu-central-1` (Frankfurt), PostgreSQL 17.
- URL: `https://dsewztxveqgwhyuyyyoq.supabase.co`.
- Frontend actual: HTML, CSS y JavaScript; despliegue mediante GitHub Pages.
- No se ha confirmado un entorno de staging separado.
- El historial de migraciones consultado en Supabase estaba vacío. El repositorio contiene `supabase/schema.sql`; establecer un flujo de migraciones versionadas antes de cambios estructurales importantes.

**Credenciales:** el frontend usa una clave publishable/anon, diseñada para ser pública y que no sustituye a RLS. Nunca guardar/publicar claves secret/service_role, claves de proveedores IA, contraseñas ni tokens privados. No solicitar contraseñas por chat.

## 4. Auditoría técnica inicial — estado observado

### 4.1 Frontend

Archivos principales:
- `index.html`: página pública y punto de entrada.
- `css/app.css`: estilos.
- `js/auth.js`: registro, login, recuperación, unión a temporadas y gestión de miembros.
- `js/cloud.js`: cliente Supabase, RPC, sincronización, realtime y llamada a IA.
- `js/store.js`: estado, serialización y persistencia de temporadas/documentos.
- `js/core.js`: navegación, renderizado y avisos de interfaz.
- `js/views1.js`: inicio y partidos.
- `js/views2.js`: plantilla, ficha de jugador y entrenamientos.
- `js/views3.js`: informes, temporadas, ajustes y asistente de creación.
- `js/calc.js`, `js/util.js`, `js/export.js`: cálculos, utilidades y exportación.

La aplicación actual contempla registro, login, recuperación, temporadas, códigos de invitación, roles de propietario/editor/lector, jugadores, partidos, convocatorias, entrenamientos, informes, exportaciones y sincronización.

### 4.2 Modelo de datos actual

Tablas en `public`:
- `profiles`
- `seasons_meta`
- `season_members`
- `docs`
- `join_attempts`

Los datos funcionales de una temporada se guardan en `docs` como documentos JSONB, con rutas como:
- `seasons/{season_id}`
- `seasons/{season_id}/players/{player_id}`
- `seasons/{season_id}/matches/{match_id}`
- `seasons/{season_id}/training/main`
- `seasons/{season_id}/reports/{player_id}`

La tabla `docs` aplica políticas para miembros y editores de temporada. La aplicación obtiene roles desde `season_members`.

### 4.3 Datos existentes (recuento, sin exponer datos personales)

Consulta de solo lectura del 9-11-2026:
- 2 cuentas en Auth y 2 perfiles.
- 1 temporada.
- 1 miembro registrado en `season_members`.
- 33 documentos: 1 raíz de temporada, 16 jugadores, 15 partidos y 1 documento de entrenamientos.
- No se detectaron tablas específicas de clubes, equipos, auditoría de cambios ni notificaciones.
- No hay Edge Functions desplegadas en el proyecto según la consulta realizada.

Es una fotografía del momento de auditoría; los recuentos pueden cambiar.

### 4.4 Funciones SQL existentes

Gestión: `create_season`, `join_season`, `season_share`, `regenerate_join_code`, `set_code_enabled`.
Miembros: `season_members_list`, `set_member_role`, `remove_member`, `leave_season`.
Temporadas/cuenta: `delete_season`, `delete_my_account`, `my_profile`.
Autorización: `is_member`, `can_edit`, `is_owner`.
Créditos/IA: `spend_tokens`, `refund_tokens`, `refill_if_due`.

### 4.5 Avisos de seguridad y mantenimiento detectados

Resultados de los asesores Supabase:
- RLS activado sin políticas en `seasons_meta` y `join_attempts`. Revisar exposición efectiva y permisos antes de decidir corrección; no añadir políticas genéricas sin entender el flujo RPC.
- `handle_new_user()` y `rls_auto_enable()` aparecen como SECURITY DEFINER ejecutables por PUBLIC/anon/authenticated. Deben limitarse sus permisos al uso necesario. `handle_new_user` está asociado al trigger de alta de usuario y `rls_auto_enable` al event trigger `ensure_rls`; no son operaciones que deban exponerse como RPC de la aplicación. La consulta de `pg_event_trigger` confirmó ese vínculo.
- Protección de contraseñas filtradas desactivada en Auth.
- Índice pendiente en la FK `seasons_meta.owner_id`.
- Aviso de optimización de `profiles_select_own` por evaluación repetida de `auth.uid()`.
- `join_attempts` no tiene clave primaria.

Los avisos son hallazgos para investigar, no prueba automática de una brecha explotable. No cambiar permisos/políticas sin revisar dependencias y probar registro, acceso, invitación y sincronización.

### 4.6 Estado de Fase 1

Las funcionalidades específicas de clubes/equipos/director deportivo, registro de cambios y notificaciones agrupadas **no aparecen implementadas** en el modelo de datos ni en las vistas examinadas. La aplicación existente se organiza alrededor de temporadas individuales.

### 4.7 Despliegue, estructura y otros hallazgos

- `index.html` carga expresamente los módulos desde `js/` y los estilos desde `css/`; esas son las rutas activas del frontend publicado.
- El repositorio conserva copias antiguas en la raíz de varios archivos que también existen en `js/` y `css/`. En algunos casos coinciden, pero `core.js` de la raíz y `js/core.js` tienen hashes distintos. Para evitar editar el archivo equivocado, los cambios del frontend deben hacerse en las rutas que carga `index.html`.
- Hay páginas legales tanto en la raíz como en `legal/`; el HTML principal enlaza las páginas dentro de `legal/`. La documentación debe señalar una única fuente canónica y revisar los textos legales antes de un lanzamiento público.
- El código fuente de la Edge Function `ai-report` está en `supabase/functions/ai-report/`, pero el proyecto Supabase no devuelve ninguna función desplegada. Por tanto, la función IA no debe darse por operativa en producción.
- El archivo `GUIA.md` describe la publicación mediante GitHub Pages y la configuración del proyecto. Debe actualizarse cuando se consolide el nuevo modelo de clubes y equipos.
- El usuario facilitó la URL publicada y un enlace directo a `/#partido-2`. La herramienta de navegación no pudo recuperar la página en esta sesión; la URL por sí sola no confirma que la ruta cargue correctamente en el navegador del usuario.

## 5. Plan de trabajo

### Bloque A — preservar y entender
- [x] Acceder al repositorio y Supabase.
- [x] Inventariar archivos principales.
- [x] Inspeccionar tablas, funciones, políticas y recuentos.
- [x] Crear este documento maestro inicial.
- [ ] Confirmar que el enlace publicado carga correctamente en navegador.
- [ ] Revisar completamente funciones SQL sensibles y reglas RLS.
- [ ] Obtener/exportar una copia de seguridad verificable antes de cambios.
- [ ] Definir estrategia de migraciones versionadas y rollback.

### Bloque B — seguridad y preparación
- [ ] Revisar permisos de funciones SECURITY DEFINER y triggers.
- [ ] Revisar Auth, confirmación de correo y protección de contraseñas.
- [ ] Verificar RLS con pruebas de dos cuentas y roles distintos.
- [ ] Corregir hallazgos confirmados y volver a ejecutar asesores.
- [ ] Definir migración compatible para el modelo de temporadas.

### Bloque C — Fase 1 funcional
- [ ] Diseñar entidades Club, Team y membresías/roles de club.
- [ ] Definir relación de temporadas actuales con equipos sin perder datos.
- [ ] Crear panel del director deportivo.
- [ ] Crear y gestionar equipos con límite por club.
- [ ] Permitir al director acceder a todos los equipos de su club.
- [ ] Implementar registro de cambios: actor, fecha, entidad, campo, valor anterior y nuevo.
- [ ] Implementar notificaciones agrupadas y estados de lectura.
- [ ] Vincular el Prebenjamín existente al club.
- [ ] Probar permisos de propietario, director, entrenador y lector.

### Bloque D — validación y entrega
- [ ] Pruebas funcionales en escritorio y móvil.
- [ ] Pruebas de aislamiento entre clubes.
- [ ] Pruebas de invitación, revocación y cambios de rol.
- [ ] Verificar que temporadas, jugadores, partidos y asistencias siguen intactos.
- [ ] Actualizar este documento con cambios, migraciones, commits y resultados.
- [ ] Dar Fase 1 por terminada solo tras las pruebas.

### Fases posteriores
- [ ] Fase 2: panel de avisos de IA.
- [ ] Fase 3: identidad e historial de jugadores entre temporadas/categorías.
- [ ] Fase 4: deshacer cambios con gestión de conflictos.

## 6. Reglas de trabajo y seguridad

1. Auditar antes de modificar.
2. No borrar ni sobrescribir datos sin copia de seguridad y autorización explícita.
3. Priorizar migraciones aditivas y compatibles; no reconstruir la base desde cero.
4. No usar datos reales de menores en pruebas; utilizar datos ficticios.
5. Diseñar permisos con mínimo privilegio y probar accesos entre clubes.
6. No usar `user_metadata` editable por el usuario para decisiones de autorización.
7. No exponer claves secret/service_role ni credenciales privadas en frontend.
8. Tras cada cambio: ejecutar pruebas, consultar asesores y registrar resultado.
9. Cada commit relevante debe quedar reflejado aquí con fecha, archivos afectados y motivo.
10. Mantener las funcionalidades aplazadas en la hoja de ruta.

## 7. Registro de actividad

| Fecha | Trabajo | Resultado |
|---|---|---|
| 2026-11-09 | Conexión a GitHub y Supabase | Acceso a repositorio y proyecto confirmado |
| 2026-11-09 | Auditoría inicial de repositorio | Aplicación HTML/CSS/JS con gestión de temporadas identificada |
| 2026-11-09 | Auditoría inicial de Supabase | 5 tablas, 1 temporada y 33 documentos; sin migraciones registradas |
| 2026-11-09 | Revisión de seguridad inicial | Hallazgos RLS, SECURITY DEFINER, Auth e índices documentados; confirmado que rls_auto_enable es event trigger ensure_rls |
| 2026-11-09 | Documento maestro | Primera versión creada; Fase 1 pendiente |
| 2026-11-09 | Revisión de rutas y despliegue | `index.html` confirma uso de `js/` y `css/`; detectadas copias duplicadas y Edge Function IA no desplegada |

## 8. Pendiente inmediato

Completar la revisión de funciones y políticas, comprobar la web publicada en una sesión de prueba, y preparar una copia de seguridad verificable. Después presentar el diseño de migración de clubes/equipos antes de aplicar cambios.

## 9. Revisión de continuidad — 9 de noviembre de 2026

### 9.1 GitHub y separación entre ramas

- Rama auditada: `main`. HEAD observado antes de esta actualización: `19faea9c739d08bc421778bb9061ef24bf6ca8af` (`docs: clarify trigger function security findings`).
- Los tres commits más recientes de `main` son documentales: `19faea9`, `33c9bfe` y `528cb85`. Los dos commits anteriores del listado son cargas iniciales de archivos. No se observan cambios recientes de código en `main`.
- El estado combinado de CI para el HEAD consultado no devuelve comprobaciones registradas; esto no equivale a una compilación o prueba superada.
- Existe `feature/fase-1-clubes-equipos`, que está **50 commits por delante y 0 por detrás** de `main`. No está fusionada ni publicada por esta revisión.
- Esa rama incorpora prototipos y documentación adicionales, entre ellos `demo-club.html`, `js/demo-club.js`, un catálogo de competiciones y un planificador. La documentación de esa rama describe el demo con 15 equipos ficticios y dos directores deportivos equivalentes; usa almacenamiento local y no está conectado a Auth ni a Supabase. Calendario y comunicaciones siguen pendientes en el prototipo.
- Diferencia funcional relevante: `js/store.js` de `main` no persiste `kit`, `meetingTime`, `meetingPlace` ni `callMessageMode`; esos campos sí aparecen en la rama de desarrollo. Por tanto, las mejoras recientes de mensajes de convocatoria no forman parte de `main` ni deben darse por publicadas.
- Antes de fusionar, revisar los 50 commits como conjunto, separar prototipos de funcionalidades terminadas y validar regresiones. No se ha realizado merge ni despliegue.

### 9.2 Estado vivo de Supabase — consulta de solo lectura

- Proyecto: estado `ACTIVE_HEALTHY`, PostgreSQL 17.11, región `eu-central-1` (Frankfurt).
- Siguen existiendo 5 tablas públicas: `profiles` (2 filas), `seasons_meta` (1), `season_members` (1), `docs` (33) y `join_attempts` (0).
- No hay migraciones registradas y no hay Edge Functions desplegadas.
- No existen todavía tablas de clubes, equipos, membresías de club, auditoría de cambios ni notificaciones. La Fase 1 no está implementada en la base de datos.
- RLS está activado en las cinco tablas. Hay seis políticas: cuatro en `docs` (SELECT/INSERT/UPDATE/DELETE), una en `profiles` (solo perfil propio) y una en `season_members` (miembros de la temporada). `seasons_meta` y `join_attempts` no tienen políticas.
- ACL de tablas comprobadas en vivo: `anon` no tiene privilegios directos sobre ninguna de las cinco tablas. `authenticated` tiene CRUD en `docs`, SELECT en `profiles` y `season_members`, y ningún privilegio directo en `seasons_meta` ni `join_attempts`. Por ello, el aviso de RLS sin políticas en estas dos últimas tablas no implica por sí solo acceso directo por REST; el acceso previsto se canaliza mediante funciones SECURITY DEFINER y debe seguir revisándose función por función.
- Hay 17 funciones SECURITY DEFINER ejecutables por `authenticated`. Solo dos de ellas, `handle_new_user()` y `rls_auto_enable()`, también son ejecutables por `anon`. La primera está asociada al trigger `on_auth_user_created` de `auth.users`; la segunda al event trigger `ensure_rls`. Son funciones internas, no RPC de la aplicación, y sus permisos requieren una revocación específica y probada. No revocar en bloque las RPC de temporada que sí necesita la aplicación.
- Las funciones internas de Silbatos consultadas (`spend_tokens`, `refund_tokens`, `refill_if_due`) no son ejecutables por `anon` ni por `authenticated`. Las funciones SECURITY DEFINER consultadas tienen `search_path` fijado; `rls_auto_enable` usa `pg_catalog`.
- Asesores de seguridad: dos avisos INFO por RLS sin políticas; dos funciones SECURITY DEFINER accesibles por anon (WARN); 17 accesibles por usuarios autenticados (WARN); y protección de contraseñas filtradas desactivada (WARN).
- Asesores de rendimiento: FK `seasons_meta.owner_id` sin índice; optimización pendiente de `profiles_select_own` por evaluación de `auth.uid()`; `join_attempts` sin clave primaria; e índice `join_attempts_idx` sin uso observado. El asesor de salud no devuelve hallazgos.
- No se han modificado datos, tablas, funciones, permisos, políticas ni configuración de Auth. Tampoco se ha aplicado ninguna migración.

### 9.3 Comprobaciones del frontend en main

- Se comprobó la sintaxis de los 11 módulos JavaScript cargados por `index.html`: **11/11 parsean sin errores** (`calc`, `util`, `store`, `core`, `views1`, `views2`, `export`, `views3`, `cloud`, `auth`, `boot`).
- Es una comprobación estática de sintaxis, no una prueba de ejecución. No se ha probado la web en navegador, móvil, escritorio, ni el portapapeles. No se afirma que la aplicación funcione correctamente en esos entornos.
- La landing de `main` anuncia informes con IA y menciona un plan premium/Silbatos, pero el proyecto no tiene Edge Functions desplegadas. El esquema conserva campos heredados de plan y créditos. Antes de un lanzamiento debe revisarse que la landing no prometa IA operativa que no está desplegada. No se implementarán cobros ni suscripciones en Fase 1; estos elementos existentes no amplían el alcance acordado.

### 9.4 Estado y siguientes pasos

La Fase 1 sigue pendiente en `main` y en la base de datos: clubes, equipos, director deportivo, límite inicial de 12 equipos por club, auditoría con valor anterior/nuevo, notificaciones agrupadas y vinculación compatible del Prebenjamín existente.

Orden recomendado:
1. Obtener una copia de seguridad y comprobar que el procedimiento de restauración es utilizable antes de cualquier DDL o cambio de permisos.
2. Revisar los cuerpos y ACL de las funciones SECURITY DEFINER, preparar una corrección mínima para `handle_new_user` y `rls_auto_enable`, y definir pruebas de alta de cuenta y event trigger. No aplicar todavía.
3. Revisar la configuración Auth y valorar activar la protección de contraseñas filtradas, con autorización y prueba de recuperación/registro.
4. Preparar migraciones versionadas y rollback para Club, Team, membresías, auditoría y notificaciones, manteniendo las tablas y documentos de temporada actuales.
5. Probar con cuentas ficticias los roles de propietario, director deportivo, entrenador y lector, incluido aislamiento entre clubes y conservación íntegra de los documentos existentes.
6. Revisar y validar la rama de desarrollo antes de decidir qué cambios se integran en `main`.

Se mantiene fuera de Fase 1 cualquier cobro o suscripción. Se mantienen en la hoja de ruta posterior los avisos de IA, la identidad e historial de jugadores entre categorías/temporadas y la opción de deshacer cambios.

### 9.5 Actividad de esta revisión

| Fecha | Trabajo | Resultado |
|---|---|---|
| 2026-11-09 | Revisión de commits y ramas de GitHub | HEAD de main `19faea9`; tres commits recientes documentales; rama feature 50 commits por delante, sin merge |
| 2026-11-09 | Comparación de frontend entre ramas | Confirmado que los campos de equipación y mensaje de convocatoria están en feature, no en main |
| 2026-11-09 | Auditoría de tablas, RLS y ACL en Supabase | Cinco tablas; seis políticas; sin acceso directo de anon a tablas; seasons_meta y join_attempts sin grants directos a usuarios de API |
| 2026-11-09 | Revisión de funciones y event triggers | 17 funciones SECURITY DEFINER para authenticated; handle_new_user y rls_auto_enable también accesibles por anon y vinculadas a triggers |
| 2026-11-09 | Asesores de Supabase | Persisten avisos de seguridad y rendimiento; salud sin hallazgos |
| 2026-11-09 | Validación estática de JavaScript en main | 11/11 módulos parseados; sin prueba de navegador |
| 2026-11-09 | Cambios de producción | Ninguno: solo lecturas; sin migraciones, cambios de permisos ni modificaciones de datos |


## 10. Revisión de continuidad — 10 de noviembre de 2026

### 10.1 Cambios nuevos detectados en `main`

- Comparación entre el commit documental anterior `247cbab430a9e4e323ea28db5ca29e905d70d352` y `main`: **3 commits posteriores**, con cambios en **8 archivos**: `css/app.css`, `css/demo-club.css`, `demo-club.html`, `docs/GUIA_PRESENTACION_BANQUILLO.md`, `index.html`, `js/calc.js`, `js/demo-club.js` y `js/views1.js`. No son cambios únicamente documentales: incluyen interfaz y lógica JavaScript.
- El `main` observado antes de actualizar este documento corresponde a `1e369f6830786556ffb66a837decd62a6cb7a2fa`. La landing enlaza ahora explícitamente a `demo-club.html` y aclara que la gestión de clubes conectada a cuentas está en desarrollo.
- Se añadió una guía de presentación de 5–7 minutos. El código de `js/demo-club.js` confirma que la demo usa datos ficticios y `localStorage`, no Auth ni Supabase. Incluye equipos, dos perfiles de dirección, instalaciones, calendario, avisos de ejemplo y comunicaciones. Su existencia en `main` no acredita pruebas funcionales de navegador.
- **Advertencia de alcance:** la demo contiene **15 equipos ficticios**, mientras que la Fase 1 acordada limita inicialmente a **12 equipos por club**. La demo no representa todavía una regla de negocio validada en servidor; antes de implementar Fase 1, definir el tratamiento de clubes con más de 12 equipos y aplicar el límite en backend con transacciones/validaciones seguras, no solo en interfaz.
- La rama `feature/fase-1-clubes-equipos` ha divergido respecto de `main`: comparación actual **59 commits por delante y 4 por detrás**. No fusionar automáticamente: revisar las diferencias y resolver el desfase antes de integrar mejoras de convocatorias y el prototipo.
- No se ha ejecutado una prueba de navegador ni se ha comprobado la publicación efectiva de GitHub Pages; no se declara la web validada.

### 10.2 Estado vivo de Supabase (solo lectura, 2026-11-10)

- Proyecto `ACTIVE_HEALTHY`, PostgreSQL 17.11; las cinco tablas públicas siguen con RLS activo.
- Recuentos aproximados devueltos por el listado de tablas: `profiles` 2, `seasons_meta` **2**, `season_members` **3**, `docs` **54**, `join_attempts` 0. Frente al 9-11, han aumentado temporadas, membresías y documentos. **Son recuentos del conector, no una auditoría de quién los creó ni una verificación de integridad**; no se han consultado identidades ni documentos de menores.
- Consulta SQL de metadatos de solo lectura: **6 políticas RLS**, **17 funciones SECURITY DEFINER ejecutables por authenticated**, **2 por anon**, y **0 tablas de Fase 1** entre `clubs`, `teams`, `club_members`, `audit_log` y `notifications`.
- **0 migraciones registradas** y **0 Edge Functions desplegadas**. El crecimiento de registros no demuestra por sí solo cambios de esquema.
- Los asesores de seguridad mantienen: dos tablas con RLS sin políticas (`seasons_meta`, `join_attempts`), las dos funciones SECURITY DEFINER accesibles por anon (`handle_new_user`, `rls_auto_enable`), 17 accesibles por authenticated y protección de contraseñas filtradas desactivada.
- Los asesores de rendimiento señalan FK sin índice (`seasons_meta.owner_id`), optimización de `profiles_select_own` y ausencia de PK en `join_attempts`. El asesor de salud no devuelve hallazgos. No se debe interpretar cada aviso como una vulnerabilidad explotada.
- **No se han realizado escrituras en Supabase, migraciones, cambios de Auth, RLS, permisos ni datos.**

### 10.3 Próximas acciones priorizadas

1. **Respaldo verificable y plan de recuperación** antes de cualquier cambio de esquema o permisos; documentar cómo comprobar restauración sin tocar producción.
2. Revisar con detalle cuerpos, grants y llamadas de las funciones SECURITY DEFINER, preparar un cambio mínimo y pruebas de registro/invitación; **no aplicarlo sin autorización**.
3. Definir esquema aditivo de clubes, equipos, membresías y directores con aislamiento entre clubes, máximo inicial de 12 equipos y compatibilidad con las temporadas/documentos JSONB existentes.
4. Diseñar auditoría con actor, fecha, entidad, campo, valor anterior y nuevo; notificaciones agrupadas y estado leído; y vinculación del Prebenjamín mediante referencia, sin copiar ni borrar sus documentos.
5. Preparar pruebas automatizadas con datos ficticios de permisos, concurrencia al crear el equipo número 13, cambios de director, auditoría, notificaciones y aislamiento. Comprobar demo en navegador antes de afirmar que funciona.
6. Revisar diferencias entre `main` y `feature/fase-1-clubes-equipos` y decidir integración por bloques. No implementar cobros ni suscripciones. Mantener después avisos IA, identidad/historial de jugadores y deshacer cambios.

### 10.4 Registro de esta revisión

| Fecha | Trabajo | Resultado |
|---|---|---|
| 2026-11-10 | Comparación GitHub desde `247cbab` | 3 commits posteriores, 8 archivos modificados o añadidos; demo de club y landing ahora en main |
| 2026-11-10 | Revisión del prototipo y guía | Demo ficticia local de 15 equipos; diferencia con límite de 12 documentada |
| 2026-11-10 | Comparación entre ramas | Feature 59 commits por delante y 4 por detrás de main; divergencia pendiente de resolver |
| 2026-11-10 | Lecturas de Supabase y asesores | 5 tablas, recuentos 2/2/3/54/0; 6 políticas; 17/2 funciones SECURITY DEFINER; sin migraciones ni Edge Functions |
| 2026-11-10 | Cambios efectuados durante la revisión | Solo este documento; ninguna modificación de base de datos, permisos ni código funcional |

## 11. Revisión de continuidad — 11 de noviembre de 2026

### 11.1 Cambio sustancial respecto al 10 de noviembre

- Desde el commit documental `f083efa399adf1f8256d04341115a4fbcf2dda9c`, `main` registra **22 commits posteriores** y cambios en **25 archivos** (comparación de GitHub realizada el 11-11). Hay código nuevo, interfaz, documentación y cuatro scripts SQL; ya no es correcto describir la Fase 1 como completamente ausente.
- Nuevos elementos relevantes: `clubes.html`, `js/clubs-beta.js`, `css/clubs-beta.css`, `js/club-planner.js`, `js/club-crest.js`, `js/club-theme.js`, `js/file-picker.js`, `js/kit-editor.js`, `js/kit-mockup.js`, `js/demo-club-ux.js`, sus estilos, y cuatro scripts en `supabase/`. También cambiaron `index.html`, `js/core.js` y la demo.
- `docs/FASE1_CLUBES_INTEGRACION.md` describe la página conectada a Supabase, el alta de clubes/equipos, vinculación manual de temporadas por su propietario, resumen estadístico y códigos de dirección. `docs/BETA_GESTION_EQUIPOS_CUERPO_TECNICO.md` documenta archivo reversible de equipos y cuatro cargos organizativos. **Los cargos del directorio NO conceden acceso a los documentos de temporada**: las invitaciones y permisos de temporada siguen separados.
- La rama `feature/fase-1-clubes-equipos` sigue divergente: **59 commits por delante y 27 por detrás** de `main`. No fusionar sin análisis de conflictos y regresiones.
- La demo ficticia continúa siendo distinta de `clubes.html` y no prueba el funcionamiento real de la beta.

### 11.2 Supabase — verificación de solo lectura

- Proyecto `ACTIVE_HEALTHY`, PostgreSQL 17.11; **10 tablas públicas** con RLS habilitado: las cinco originales y `banquillo_clubs`, `banquillo_club_directors`, `banquillo_teams`, `banquillo_club_codes`, `banquillo_team_staff`.
- Recuentos informativos del conector: perfiles 2; temporadas 2; miembros de temporada 3; documentos 54; intentos 0; clubes 1; directores de club 0; equipos 1; códigos de club 0; miembros del directorio técnico 2. No se consultaron nombres ni datos de menores.
- **Cuatro migraciones YA REGISTRADAS**: `20261111010109 banquillo_clubes_fase1_base_20261111`; `20261111010305 banquillo_clubes_directores_codigos_20261111`; `20261111010917 banquillo_seguridad_basica_beta_20261111`; `20261111141404 banquillo_gestion_equipos_cuerpo_tecnico_20261111`. Esta revisión **no las ejecutó**. Los scripts correspondientes están en `supabase/clubes_fase1_borrador.sql`, `supabase/clubes_directores_codigos.sql`, `supabase/seguridad_basica_beta.sql` y `supabase/gestion_equipos_cuerpo_tecnico_20261111.sql`.
- **19 políticas RLS**: directores de club 3, clubes 3, personal técnico 4, equipos 3, documentos 4, perfiles 1, miembros de temporada 1. `banquillo_club_codes`, `join_attempts` y `seasons_meta` siguen sin políticas. Los códigos de club están diseñados para consulta mediante RPC con autorización y sin grants directos a usuarios API.
- **19 funciones SECURITY DEFINER ejecutables por `authenticated` y 0 por `anon`** según metadatos. La migración de seguridad revocó la ejecución directa de `handle_new_user()` y `rls_auto_enable()`, añadió índice a `seasons_meta.owner_id` y optimizó `profiles_select_own`. Comprobar en navegador los flujos de alta y acceso tras esos cambios.
- **0 Edge Functions** desplegadas; no dar por operativos los informes IA. Asesor de salud: sin avisos.
- Asesor de seguridad: tres tablas con RLS sin políticas, 19 RPC SECURITY DEFINER accesibles a autenticados y protección de contraseñas filtradas desactivada. Revisar autorizaciones de cada RPC; el aviso no prueba una brecha por sí solo.
- Asesor de rendimiento: `join_attempts` sin PK; tres índices aún sin uso observado (dos nuevos y el índice nuevo de `seasons_meta`). No eliminarlos por una muestra de uso tan corta.
- **No se ejecutó ninguna escritura, migración ni modificación de Auth, RLS, permisos o datos durante esta revisión.** No se ha verificado en esta revisión una copia restaurable ni un rollback probado para las cuatro migraciones ya aplicadas.

### 11.3 Alcance real de Fase 1 y pruebas

- **Parcialmente implementado**: entidades de clubes/equipos/directores, RLS, límite transaccional de **12 equipos activos** por club, máximo de dos directores adicionales, códigos de invitación, asociación opcional a temporada, directorio de cuatro cargos y archivado/restauración de equipos.
- Los documentos del repositorio afirman pruebas SQL reversibles de permisos y cargos, y parseo de `js/clubs-beta.js`; son **pruebas documentadas por implementaciones previas, no reproducidas por esta revisión**. No se ha realizado prueba visual ni prueba extremo a extremo de GitHub Pages, móvil, escritorio o sesión real.
- **Pendiente de Fase 1**: registro de auditoría persistente con actor/fecha/campo/valor anterior/valor nuevo; notificaciones agrupadas con estado leído (los avisos de la página son consultas al abrir, no notificaciones persistentes); prueba segura y confirmación de vinculación del Prebenjamín existente; validación de que la dirección accede únicamente a temporadas autorizadas.
- No confundir directorio técnico informativo con permisos de entrenador. El archivado oculta el equipo activo sin borrar la temporada; confirmar que las políticas y el guard evitan reactivaciones no autorizadas y respetan el máximo de doce bajo concurrencia.
- La página de clubes real existe en `main`, pero **no se ha demostrado su funcionamiento en un navegador**; no afirmar que la beta está lista para producción.
- No implementar cobros ni suscripciones. Conservar en fases posteriores avisos de IA, identidad/historial de jugadores entre categorías y deshacer cambios.

### 11.4 Prioridades siguientes y control de cambios

1. **Urgente:** obtener copia de seguridad verificable y diseñar restauración/rollback documentado de las cuatro migraciones ya aplicadas, sin alterar datos reales.
2. Auditar detalladamente los permisos efectivos, las 19 funciones SECURITY DEFINER y las nuevas políticas RLS; validar separación entre clubes, revocación de directores, acceso a temporadas y registro/recuperación. No modificar producción sin autorización.
3. Revisar integridad de vinculación de temporadas y capacidad de 12 equipos activos con pruebas aisladas y datos ficticios; no enlazar ni modificar automáticamente el Prebenjamín real.
4. Diseñar migraciones aditivas de **auditoría anterior/nuevo** y **notificaciones agrupadas** con pruebas y rollback; no desplegar aún.
5. Verificar beta en navegador real y móvil; comparar rama feature divergente antes de integrar cambios.
6. Revisar configuración de protección de contraseñas filtradas y textos de landing que prometan funciones no desplegadas.

| Fecha | Trabajo | Resultado |
|---|---|---|
| 2026-11-11 | GitHub: comparación con `f083efa` | 22 commits, 25 archivos; nueva beta conectada y scripts SQL en main |
| 2026-11-11 | GitHub: comparación de ramas | Feature 59 por delante, 27 por detrás; sin merge |
| 2026-11-11 | Supabase: tablas, migraciones y metadatos | 10 tablas, 4 migraciones, 19 políticas, 19/0 SECURITY DEFINER para authenticated/anon, 0 Edge Functions |
| 2026-11-11 | Asesores de seguridad/rendimiento/salud | Persisten avisos descritos; salud sin hallazgos |
| 2026-11-11 | Código y documentación | Revisados SQL de clubes, directores, seguridad y personal técnico; identificadas funciones parciales y pendientes |
| 2026-11-11 | Cambios de esta revisión | Solo documento maestro; sin escrituras en Supabase ni cambios funcionales |

## 12. Preparación de lanzamiento beta — 12 de noviembre de 2026

### 12.1 Enlaces oficiales y estado de entrega

- **Web de registro e inicio de sesión:** https://carlosbieravazquez-prog.github.io/Banquillo/
- **Dirección Deportiva con cuenta:** https://carlosbieravazquez-prog.github.io/Banquillo/clubes.html
- **Repositorio de producción:** https://github.com/carlosbieravazquez-prog/Banquillo (rama `main`).
- **Documento maestro:** `docs/ESTADO_Y_HOJA_DE_RUTA.md`.
- **Estado recomendado:** beta pública controlada / pilotos con clubes, **no lanzamiento general sin una prueba real de extremo a extremo y revisión de privacidad**. La publicación del código no equivale a una certificación de seguridad ni a una prueba de navegador.

### 12.2 Pulido de las dos áreas integrado en main

- **Pull Request #22, fusionada el 12-11:** https://github.com/carlosbieravazquez-prog/Banquillo/pull/22; commit de integración `7dc385262490eb7a8dde8d63d106a6d1e6754ded`.
- **Entrenador:** eliminado «Clubes · Beta» de la barra lateral; se conserva el acceso a Dirección Deportiva desde Temporadas cuando corresponda. Ajustes de menú, estados activos, contraste en tarjetas de temporadas y estilos de móvil/escritorio.
- **Dirección Deportiva:** eliminados los botones duplicados de guardar/restaurar configuración de la cabecera. La descarga/restauración JSON permanece en Ajustes, con aclaración de alcance: incluye configuración de club/equipos, **no** jugadores, actas, personal ni permisos; **no** sustituye una copia de seguridad completa de Supabase. Filtro F7/F11 limitado a la vista Equipos; el resumen lista todos los equipos sin aplicar silenciosamente ese filtro. Franja de fecha/próxima jornada limitada a Inicio y calendarios. Mejoras de menú, contraste, navegación móvil y atributos accesibles `aria-current` y `aria-pressed`.
- **Página pública:** nombre corto Banquillo y acceso más claro a Dirección Deportiva; versiones de recursos CSS/JS actualizadas para reducir problemas de caché.
- **Archivos modificados:** `js/core.js`, `css/app.css`, `js/clubs-official.js`, `css/clubs-official.css`, `index.html`, `clubes.html`.
- **Pruebas ejecutadas:** validación sintáctica de los dos JavaScript; 16 comprobaciones de estructura/comportamiento; simulación del render de Avisos, Equipos e Inicio; validación del balance de etiquetas HTML de Ajustes; comprobación de que los seis archivos están en `main`. No se modificó Supabase en este bloque. **No se realizaron pruebas reales de navegador autenticado ni de móvil físico.**

### 12.3 Puertas de salida para un lanzamiento general

1. Registrar una cuenta de prueba, confirmar correo si está habilitado, cerrar sesión, volver a entrar y recuperar contraseña.
2. Probar dos cuentas distintas: entrenador y director; verificar aislamiento entre clubes y que un miembro sin permiso no puede leer ni modificar temporadas ajenas.
3. Crear un club y un equipo ficticios; comprobar el flujo de invitación, cargos, archivado/restauración y calendario sin alterar datos deportivos reales.
4. Verificar que los datos de jugadores menores no se exponen a cuentas no autorizadas; revisar textos de privacidad, consentimiento y retención aplicables.
5. Probar navegación, accesibilidad y formularios en móvil y escritorio con una sesión real; corregir errores antes de anunciar lanzamiento general.
6. Comprobar respaldo completo y restauración de Supabase; el JSON de configuración de Ajustes **no** es una copia completa.
7. Repetir los asesores de seguridad y revisar la configuración Auth y las funciones SECURITY DEFINER pendientes. No dar por disponibles servicios IA no desplegados.

**Decisión de producto:** puede compartirse la web para un piloto beta con usuarios informados de su estado. La apertura a clubes en producción a gran escala queda condicionada a superar las pruebas anteriores.

## 13. Auditoría visual y corrección de contraste — 12 de noviembre de 2026

**Integrado en producción (código `main`):** Pull Request [#23](https://github.com/carlosbieravazquez-prog/Banquillo/pull/23), commit `c69b9985fdd79c4f121196909c43956fb1b24572`.

### Incidencia reportada

Captura de la pantalla de primera entrada con sesión iniciada: el fondo radial azul oscuro se superponía al título, el botón de demostración y las invitaciones se veían prácticamente blancos sobre tarjetas claras y el botón «Mi cuenta» ocupaba casi toda la cabecera.

### Causa identificada y solución

- La pantalla de bienvenida combinaba superficies blancas con variables de texto del modo oscuro automático según el sistema operativo. El degradado radial oscuro cruzaba los encabezados. Se ha adoptado un **tema claro estable por defecto**; el bloque CSS de tema oscuro explícito queda conservado para un futuro soporte completo.
- Se rediseñó `css/onboarding.css`: fondo claro continuo, cabecera compacta, cuenta de anchura natural, títulos de altura flexible, botones con contraste suficiente y tarjetas en rejillas de tres, dos o una columna según el ancho.
- En `index.html` se reorganizó la cabecera pública para que el formulario de registro/login preceda a la demo y se eliminaron disposiciones de cuadrícula que podían dejar el acceso en una fila incorrecta.
- Se mejoraron tamaños de letra, line-height, flexibilidad de botones, tratamiento de textos largos, diálogos, avisos, invitaciones, equipaciones, selección de archivos y barras laterales en las dos áreas y ambas demostraciones.
- En móviles, los calendarios mensuales oficial y demo permiten **desplazamiento horizontal** para mantener legibles las siete columnas en lugar de reducir el texto a 8–9 píxeles.
- Se versionaron los enlaces CSS en las cuatro páginas HTML para evitar caché obsoleta.

### Comprobaciones efectuadas

- Validación de equilibrio de llaves/comentarios/comillas de las 12 hojas CSS enlazadas por las cuatro páginas principales.
- Verificación de que todas las hojas de estilo referenciadas existen en GitHub.
- 17 verificaciones estructurales de los problemas específicos (fondo, botones, cuenta, filtros, breakpoints, calendarios, recursos).
- Cálculo de **10 pares representativos de contraste** (texto/fondo) con relaciones entre 4,68:1 y 11,75:1, superando 4,5:1 en esas muestras. **Esto no constituye una auditoría WCAG completa de todas las combinaciones de colores.**
- Comprobación posterior a la fusión de los archivos relevantes en `main`.
- **Sin cambios en JavaScript funcional, tablas, políticas RLS, Auth ni datos reales.**

### Validación pendiente

No se ha podido completar una prueba visual real en un navegador autenticado ni una inspección exhaustiva de todas las rutas en dispositivos y tamaños de letra ampliados. Antes del lanzamiento general, verificar en escritorio y móvil: primera entrada sin temporadas, registro/login, menús de entrenador, club, formularios, calendarios y mensajes, con zoom 100 % y 200 %. Registrar capturas y corregir cualquier regresión detectada.

## 14. Revisión de continuidad — 12 de noviembre de 2026 (tarde)

### 14.1 GitHub: nuevas demostraciones y ajustes

- Comparación desde la integración visual `c69b9985fdd79c4f121196909c43956fb1b24572` hasta `main` consultado: **11 commits adicionales**, **9 archivos** añadidos o modificados: `css/demo-temporal.css`, `css/visual-fixes.css`, `demo-club-vista.html`, `demo-club.html`, `demo-equipo-vista.html`, `demo-vista.html`, `docs/ESTADO_Y_HOJA_DE_RUTA.md`, `index.html`, `js/demo-temporal.js`. La comparación incluye cambios documentales anteriores a esta revisión.
- Las páginas `demo-club-vista.html` y `demo-equipo-vista.html` presentan vistas de ejemplo separadas, con formularios de notas temporales. `js/demo-temporal.js` agrega y elimina elementos en el DOM, sin llamadas a Supabase ni almacenamiento persistente en ese módulo. Esto **no acredita** que todos los flujos de la aplicación real estén simulados o probados.
- `demo-vista.html` enlaza ambas vistas. `css/visual-fixes.css` contiene ajustes de legibilidad, flexibilidad de cabeceras y diseño móvil. Revisar visualmente en navegador antes de afirmar que los solapamientos están corregidos.
- La rama `feature/fase-1-clubes-equipos` permanece divergente: **59 commits por delante y 55 por detrás** de `main`. No se ha fusionado ni desplegado nada durante esta revisión.

### 14.2 Supabase: crecimiento del esquema y seguridad

- Proyecto `ACTIVE_HEALTHY`, PostgreSQL 17.11. **19 tablas públicas**, todas con RLS habilitado; **29 migraciones registradas** (frente a 4 en la revisión del 11-11); **25 políticas RLS**; **43 funciones SECURITY DEFINER ejecutables por authenticated**, **0 por anon**. No hay Edge Functions desplegadas. Los recuentos se han comprobado con metadatos y consulta SQL de solo lectura.
- Recuentos de tablas del conector: perfiles 3, temporadas 2, miembros de temporada 2, documentos 54, intentos de código 11; clubes 1, equipos 1, vinculación club-temporada 1, código de club 1, código de equipo 1, personal técnico 1. Son recuentos puntuales; no se han leído datos personales.
- Tablas nuevas respecto a la revisión anterior: `banquillo_club_seasons`, `banquillo_team_codes`, `banquillo_club_settings`, `banquillo_management_wallet`, `banquillo_management_charges`, `banquillo_team_messages`, `banquillo_director_events`, `banquillo_team_members`, `banquillo_match_schedules`.
- Entre las migraciones añadidas figuran gestión de códigos, vinculación de temporadas, personal técnico, invitaciones y revocación de directores, mensajería privada, actas, gestión de abandonos, planificador de partidos y actualización de reservas. **La existencia de migraciones no demuestra el funcionamiento de sus flujos ni su seguridad**. Es prioritario revisar el SQL y los controles de autorización antes de incorporar usuarios externos.
- El esquema incorpora tablas `banquillo_management_wallet` y `banquillo_management_charges` y una migración con nombre de gestión de Silbatos. Son elementos existentes observados, **no una autorización para desarrollar cobros o suscripciones**; la Fase 1 sigue excluyéndolos.
- Asesor de seguridad: **6 tablas RLS sin políticas** (`banquillo_club_codes`, `banquillo_management_charges`, `banquillo_management_wallet`, `banquillo_team_codes`, `join_attempts`, `seasons_meta`), **43 RPC SECURITY DEFINER ejecutables por authenticated** y advertencia de protección de contraseñas filtradas desactivada. Las tablas sin políticas no deben abrirse automáticamente: primero comprobar privilegios directos y uso previsto mediante RPC. [Guía de SECURITY DEFINER](https://supabase.com/docs/guides/database/database-linter?lint=0029_authenticated_security_definer_function_executable).
- Asesor de rendimiento: **8 claves externas sin índice de cobertura**, `join_attempts` sin clave primaria y un índice sin uso observado. [Guía de claves externas sin índice](https://supabase.com/docs/guides/database/database-linter?lint=0001_unindexed_foreign_keys). Asesor de salud sin avisos.
- **No se han ejecutado migraciones ni escrituras SQL en esta revisión**, ni se han modificado Auth, permisos, RLS, datos o código funcional.

### 14.3 Riesgos y siguientes pasos priorizados

1. **Bloqueante para un lanzamiento general:** verificar copia restaurable y plan de rollback de las 29 migraciones ya aplicadas; no asumir que una exportación JSON de configuración es un respaldo de base de datos.
2. Auditar primero las RPC SECURITY DEFINER sensibles (borrado/restauración de club, expulsión de director, asignación de personal, códigos de invitación, restauración de configuración, mensajes y reservas) con revisión de sus verificaciones de identidad, permisos y aislamiento entre clubes. No revocar masivamente las RPC necesarias.
3. Revisar políticas y privilegios efectivos de las 19 tablas; probar con dos cuentas ficticias independientes, sin tocar clubes, temporadas o jugadores reales.
4. Contrastar las 29 migraciones registradas con los scripts versionados del repositorio y preparar pruebas de recuperación y regresión, incluidas invitaciones, cierres, calendarios y conservación de temporadas.
5. Completar **auditoría persistente con valores anterior/nuevo** y **notificaciones agrupadas con lectura**: la existencia de mensajes/eventos no prueba que cumplan estos requisitos. Verificar vinculación del Prebenjamín existente sin alterar sus datos y mantener límite de 12 equipos activos por club.
6. Probar en navegador real ambas demostraciones y el acceso autenticado desde móvil/escritorio. Revisar que los datos de muestra sean enteramente ficticios y no reproduzcan identidades reales de menores.

Se mantienen para fases posteriores los avisos IA, identidad e historial de jugadores entre categorías y deshacer cambios. **No hay pruebas extremo a extremo ni validación visual realizadas por esta revisión.**

## 10. Auditoría de seguridad y recuperación — 13 de noviembre de 2026

### Estado y respaldo
- Supabase está ACTIVE_HEALTHY, PostgreSQL 17.11, región eu-central-1. La organización tiene plan Free y no hay ramas Supabase de desarrollo ni staging.
- 19 tablas públicas, todas con RLS activado; 25 políticas; 29 migraciones remotas; 0 Edge Functions desplegadas.
- En plan Free no se incluyen las copias diarias gestionadas de los planes Pro/Team/Enterprise. Supabase recomienda exportaciones periódicas con CLI y guardarlas fuera del proyecto. No hay herramienta conectada para listar/descargar/restaurar backups; no se ha probado recuperación.
- El archivo supabase/backup_config_club_20261111.sql restaura una configuración de club desde JSON, no es una copia completa de la base de datos.
- supabase/schema.sql es un snapshot antiguo (5 tablas, 6 políticas y 19 funciones SECURITY DEFINER) frente al estado vivo (19 tablas, 25 políticas y 43 funciones SECURITY DEFINER ejecutables por authenticated). No usarlo como backup ni como esquema actual.

### Inventario de migraciones
- La base remota registra 29 versiones aplicadas el 11-11-2026. En supabase/ hay 30 archivos SQL: 29 scripts asociados a migraciones y schema.sql como snapshot.
- Los scripts están en la raíz de supabase/, no en supabase/migrations/. El primer registro, banquillo_clubes_fase1_base_20261111, parece corresponder a clubes_fase1_borrador.sql; hay discrepancia de nombre. Se requiere mapa versionado antes de automatizar despliegues.
- Se hizo inventario estático de los 29 scripts (SECURITY DEFINER, GRANT/REVOKE, políticas, RLS y operaciones DROP) y se inspeccionaron selectivamente funciones sensibles en la base viva. No es una auditoría formal línea por línea ni una prueba de ejecución.
- No se ejecutó ninguna migración.

### Hallazgo prioritario: privilegios por defecto
- pg_default_acl confirma que postgres y supabase_admin tienen privilegios por defecto en public para anon y authenticated: SELECT, INSERT, UPDATE, DELETE, TRUNCATE, REFERENCES, TRIGGER y MAINTAIN.
- ACL efectivos observados: anon tiene INSERT/SELECT/TRUNCATE en banquillo_clubs; SELECT/UPDATE/DELETE/TRUNCATE en banquillo_teams; SELECT/TRUNCATE en banquillo_club_directors. authenticated también conserva TRUNCATE en estas tablas y DELETE en banquillo_teams.
- Las políticas RLS actuales están dirigidas a authenticated y no hay políticas anon para esas tablas, por lo que RLS filtra las operaciones de filas de anon. Sin embargo, RLS no protege frente a TRUNCATE. No se ha demostrado una vía de explotación a través de PostgREST; sí existe una configuración de privilegios excesiva que debe corregirse.
- Acción propuesta, no aplicada: corregir los default privileges de postgres y supabase_admin y revocar privilegios de cliente innecesarios en tablas existentes, concediendo solo lo que requieran los flujos probados.

### RLS, aislamiento y funciones
- Seis tablas no tienen políticas: banquillo_club_codes, banquillo_management_charges, banquillo_management_wallet, banquillo_team_codes, join_attempts y seasons_meta. Las consultas de privilegios no muestran acceso directo de anon/authenticated a ellas; parecen reservadas a funciones privilegiadas.
- Las políticas de clubes/equipos/staff/configuración relacionan los registros con el propietario o director del club. Mensajes y miembros aplican reglas de destinatario/temporada. El diseño parece orientado al aislamiento, pero no se han ejecutado pruebas con dos clubes y dos cuentas ficticias.
- El asesor informa de 43 funciones SECURITY DEFINER ejecutables por authenticated y ninguna por anon. Se revisaron selectivamente create_club_team, delete_club, eject_director, join_club, join_team, list_directors, mark_message_read, provision_team_season, remove_team_member, schedule_home_match, send_team_message y team_roster.
- Las funciones de temporada regenerate_join_code, remove_member, season_share, set_code_enabled y set_member_role delegan la autorización en is_owner(), que valida auth.uid() frente al propietario de la temporada; no deben considerarse desprotegidas solo por carecer de una comprobación textual directa.
- Falta revisar exhaustivamente las 43 funciones y sus cadenas de llamadas, incluidas invitaciones, códigos, restauraciones y bajas. No se han hecho pruebas de API ni impersonación de roles.

### Cobros fuera de alcance
- banquillo_create_club() llama a banquillo_charge_management('club', ..., 10), que descuenta saldo de Silbatos y registra un cargo. Esto contradice la decisión de Fase 1 sin cobros ni suscripciones.
- No se ejecutó la función ni se modificó ningún saldo. Preparar una corrección para eliminar el cargo de las altas de club/equipo, con pruebas de regresión, antes de cerrar Fase 1.

### Estado adicional y siguientes pasos
- Proyecto: 1 club, 1 equipo activo y 1 equipo con temporada vinculada; 0 directores adicionales, 1 registro de staff y 0 mensajes. Recuentos agregados, sin exponer datos personales.
- Asesores: protección de contraseñas filtradas desactivada; 8 claves externas sin índice; join_attempts sin clave primaria; índice seasons_meta_owner_id_idx sin uso observado.
- No se modificaron código funcional, datos, permisos, políticas, configuración Auth ni migraciones.
- Prioridad: exportar backup lógico completo con Supabase CLI, conservarlo fuera del proyecto y probar restauración local/aislada. Después preparar corrección de default ACL y permisos, revisar funciones, eliminar el cargo de Silbatos y probar aislamiento entre dos clubes ficticios.
- Bloqueo: no se considera verificada la recuperación hasta restaurar una copia fuera de producción. No cambiar permisos, políticas, DDL ni datos de producción sin copia/rollback y autorización explícita.

| Fecha | Trabajo | Resultado |
|---|---|---|
| 2026-11-13 | Estado Supabase | ACTIVE_HEALTHY, plan Free, 19 tablas con RLS, 25 políticas y 29 migraciones |
| 2026-11-13 | Inventario SQL | 29 scripts de migración identificados; schema.sql obsoleto como snapshot |
| 2026-11-13 | ACL/default privileges | Privilegios de cliente excesivos confirmados; sin cambios aplicados |
| 2026-11-13 | Funciones privilegiadas | 43 SECURITY DEFINER accesibles por authenticated; revisión selectiva |
| 2026-11-13 | Cobros | Alta de club descuenta 10 Silbatos; fuera de alcance, pendiente de corrección |
| 2026-11-13 | Backup/rollback | No verificado; pendiente exportación y restauración de prueba |
### Revisión ampliada de funciones — 13 de noviembre de 2026
- Se volvió a consultar el catálogo completo de funciones SECURITY DEFINER y se obtuvo una matriz compacta de ejecución por rol. Se confirma que 43 son ejecutables por authenticated y ninguna por anon. Otras funciones privilegiadas son helpers internos, triggers o funciones de mantenimiento no ejecutables directamente por los roles cliente.
- Las funciones de temporada regenerate_join_code, remove_member, season_share, set_code_enabled, set_member_role, delete_season y leave_season delegan autorización en is_owner()/is_member(); se deben revisar los helpers y la semántica completa, no solo buscar auth.uid() dentro de cada cuerpo.
- Hallazgo adicional de alcance: la función legacy create_season() también llama a banquillo_charge_management('solo_team', p_id, 5). Por tanto, el flujo antiguo de alta de temporada/equipo independiente puede descontar 5 Silbatos, además del cargo de 10 en banquillo_create_club(). La función banquillo_close_club_season() puede llamar a banquillo_refund_management() al cerrar una temporada. Los flujos de cargo/devolución deben quedar desactivados o separados del alcance de Fase 1, sin borrar el historial de cargos ni modificar saldos existentes.
- delete_my_account() elimina auth.users del usuario que invoca la función y reasigna o elimina sus temporadas; es una operación destructiva legítima pero debe tener confirmación reforzada y prueba de regresión en entorno aislado.
- Se verificó que las funciones usan SET search_path TO '' o pg_catalog en la muestra consultada, mitigando la resolución insegura de objetos por search_path. Esto no sustituye comprobar permisos, parámetros, autorización por objeto y funciones llamadas.
- No se ejecutaron funciones de negocio ni operaciones de escritura. La revisión ampliada fue exclusivamente de catálogo y lectura de definiciones.
### Revisión de borrado, expulsión y restauración — 13 de noviembre de 2026
- Se consultaron las definiciones vivas de banquillo_delete_club, banquillo_restore_club, banquillo_restore_club_config, banquillo_eject_director, banquillo_remove_director, banquillo_leave_club, banquillo_leave_team, banquillo_list_deleted_clubs, banquillo_provision_team_season y banquillo_transfer_linked_seasons.
- banquillo_delete_club exige auth.uid() y que el usuario sea owner; exige confirmación del nombre. Después marca el club como eliminado, cierra la temporada activa, borra el segundo director y códigos, y cambia las solicitudes/membresías de equipo a removed. También llama a banquillo_refund_management(). Es una baja lógica del club, pero incluye cambios irreversibles de acceso aunque el club pueda restaurarse.
- banquillo_restore_club solo permite al propietario reactivar deleted_at y la temporada más reciente. No reconstruye el segundo director, códigos de invitación ni membresías de equipo eliminadas por el borrado. Por tanto, el botón/restauración no equivale a deshacer el borrado completo. Documentar como restauración parcial y no prometer recuperación de accesos hasta diseñar una restauración complementaria o una baja reversible.
- banquillo_restore_club_config valida que el solicitante sea owner/director del club activo, valida formato/version/club_id y comprueba que todos los IDs de equipo pertenecen al club antes de actualizar configuración. No crea ni borra equipos; no restaura staff (lo ignora expresamente). Mantener claro que es restauración de configuración, no backup integral.
- banquillo_eject_director comprueba que el actor sea owner o director y transfiere temporadas vinculadas antes de eliminar la relación del director objetivo. El segundo director puede expulsar al owner transfiriendo la titularidad a sí mismo; el owner puede expulsar al segundo director. Esto es consistente con permisos simétricos, pero requiere prueba de regresión para confirmar la intención del producto y evitar pérdida accidental de titularidad.
- banquillo_leave_club también transfiere titularidad y temporadas si sale el owner y existe segundo director; el segundo director puede abandonar y transfiere temporadas vinculadas al owner. banquillo_leave_team impide a owner/director usar la salida de entrenador y retira la membresía del usuario autenticado.
- banquillo_provision_team_season verifica que el usuario sea owner/director del club, que el club tenga temporada activa y que el equipo no esté archivado. Crea una temporada con código deshabilitado y asigna owner al propietario del club; añade al segundo director como viewer. Esto es un diseño de acceso que merece prueba específica: la dirección del club puede gestionar mediante funciones del club, aunque en la temporada el segundo director tenga rol viewer.
- Recuento vivo confirmado: 19 tablas públicas; las 19 tienen RLS activado; ninguna tiene FORCE ROW LEVEL SECURITY; 25 políticas distribuidas en 13 tablas. Las otras 6 tablas no tienen políticas y dependen de no exponer privilegios directos a roles cliente y de las funciones SECURITY DEFINER. No se detectó ninguna tabla pública sin RLS.
- Las ACL vivas confirman privilegios directos de cliente que merecen corrección: anon conserva SELECT/TRUNCATE en banquillo_club_directors y SELECT/DELETE/TRUNCATE en banquillo_teams; authenticated conserva TRUNCATE en banquillo_clubs, banquillo_club_directors y banquillo_teams, además de DELETE en banquillo_teams. Las políticas RLS limitan operaciones por fila, pero no bloquean TRUNCATE. No se ha intentado ejecutar ninguna operación destructiva.
- Revisión de políticas: la mayoría de tablas de club filtran por owner_id o pertenencia a banquillo_club_directors; docs y season_members usan is_member/can_edit. La política de lectura de banquillo_team_messages valida destinatario y membresía de temporada, o dirección del club. La política de lectura de banquillo_match_schedules permite acceso por dirección del club o por ser miembro de season_id; falta probar que la relación entre club_id, season_id y equipo no pueda cruzarse con datos inconsistentes.
- No se realizaron cambios en Supabase ni pruebas de escritura. Todo lo anterior procede de definiciones y catálogos leídos en producción.
### Hallazgo funcional de autorización: segundo director en modo lectura — 13 de noviembre de 2026
- La función viva banquillo_provision_team_season() crea la temporada vinculada con el propietario como role='owner' y añade al segundo director con role='viewer'. Los triggers banquillo_sync_director_season_access() y banquillo_sync_legacy_linked_members() también asignan viewer a los directores.
- La función can_edit(season_id) solo devuelve true para season_members.role IN ('owner','editor'); la política RLS docs_insert/docs_update depende de can_edit().
- El frontend store.js define Store.readOnly() como true salvo que el rol sea owner o editor. La búsqueda de código en GitHub confirma que la interfaz usa esa función para decidir el modo de solo lectura.
- Resultado: aunque varias RPC de club reconocen a ambos directores como gestores, el segundo director queda como viewer en la temporada vinculada y el acceso normal de escritura a docs queda bloqueado; además el cliente marca la temporada como solo lectura. Esto no cumple la expectativa de permisos equivalentes entre ambos directores para gestionar los equipos.
- No corregir simplemente cambiando viewer por editor: eso podría mezclar el rol de Director Deportivo con el rol de entrenador/editor de la temporada y ampliar el acceso de forma no deseada. Propuesta: crear una capacidad explícita de dirección de club para las temporadas vinculadas (validando que el team.season_id coincide con la temporada y el club está activo), aplicarla de forma controlada a RLS/can_edit y al frontend, manteniendo separado el rol de entrenador. Diseñar pruebas con propietario, segundo director, entrenador del equipo y usuario de otro club.
- No se ha cambiado la función, las políticas ni el frontend. Hallazgo de revisión estática del código de main y definiciones vivas de Supabase.
### Preparación de permisos equivalentes para Dirección Deportiva — 13 de noviembre de 2026
- Implementación preparada en GitHub, todavía NO aplicada a Supabase de producción: `supabase/permisos_directores_edicion_temporadas_20261113.sql` (commit `de3a7f437d22b2faa29cf43f12b634167641dab9`).
- La migración redefine `public.can_edit(text)` para mantener los permisos actuales owner/editor y añadir edición únicamente cuando el usuario autenticado sea propietario o director del club activo que contiene el equipo vinculado a esa temporada. Exige equipo no archivado y club no eliminado. Revoca EXECUTE a PUBLIC/anon y conserva EXECUTE para authenticated, necesario para las políticas RLS existentes.
- El segundo director conserva `season_members.role='viewer'`: no se le convierte en entrenador/editor. La capacidad adicional procede de la relación de dirección del club y solo alcanza los documentos de temporadas vinculadas a equipos activos del mismo club.
- Frontend `js/store.js` actualizado (commit `eb31e4f0504ca73fc0b788750df73b677ba7d12c`): `Store.isClubManagerForSeason()` consulta el contexto de club ya cargado (`clubLinks`) y `Store.readOnly()` permite edición a un director autorizado sin cambiar su rol de temporada. Si el contexto no está disponible, el cliente permanece en solo lectura por defecto.
- Se comprobó que `clubes.html` no carga `js/store.js`; por ello se retiró una llamada de sincronización que no tenía efecto en esa página y se restauró su referencia de caché original (commits de limpieza `0b56ccf324f6a158f6dc61398f0305976f36e1c5` y `4df1f2f0fc61b42bdb1f14001287aa5a3be4b8f3`). La actualización efectiva de permisos se realiza en el área del entrenador mediante `js/store.js`.
- La autorización real sigue siendo la política RLS de `docs` mediante `can_edit()`. El estado del frontend es solo presentación; no concede acceso por sí mismo.
- Pruebas pendientes antes de producción: (1) propietario puede editar temporada vinculada; (2) segundo director puede editarla; (3) entrenador editor conserva su acceso; (4) entrenador viewer no gana escritura; (5) director de club A no puede editar temporada de club B; (6) director pierde acceso tras expulsión/abandono; (7) equipo archivado o club eliminado deja de conceder permiso; (8) temporada independiente no vinculada no concede acceso al director.
- No se ejecutó la migración en Supabase, ni se hicieron escrituras de datos. No se ha probado el flujo en navegador ni se afirma que la corrección funcione en producción. Falta validar sintaxis SQL en entorno aislado, ejecutar pruebas con cuatro cuentas ficticias y revisar el resultado de RLS.
- Supabase Security Advisor consultado el 13/11/2026: 6 tablas con RLS sin políticas (`banquillo_club_codes`, `banquillo_management_charges`, `banquillo_management_wallet`, `banquillo_team_codes`, `join_attempts`, `seasons_meta`); confirmar que los privilegios directos están revocados y que el acceso exclusivo por RPC es intencional. También informa de 43 funciones SECURITY DEFINER ejecutables por authenticated y de protección contra contraseñas filtradas desactivada. Estos avisos requieren clasificación individual; no se deben revocar permisos en bloque porque varias RPC son necesarias para la app.
- Siguiente paso: probar esta migración en una base aislada/restaurada y revisar los seis hallazgos RLS sin políticas y las ACL directas de tablas. Solo después de backup verificable, plan de rollback y autorización explícita se podrá desplegar a producción.
- Caché de navegador: la referencia efectiva en `index.html` quedó en `js/store.js?v=20261113-director-permissions-v2` (commit `f6d6c3987448658fd9530f5fdf0b37d62da10e4a`). No se cambió la referencia de `clubes.html`.

- Despliegue gradual seguro: el frontend consulta también la RPC existente `can_edit(sid)` para cada temporada administrada y solo habilita edición si RLS devuelve `true`. Antes de aplicar la migración, el segundo director permanece en solo lectura; después de aplicarla y refrescar el contexto, se habilita. Si la RPC falla, el comportamiento es cerrado (solo lectura). Cambio en `js/store.js`, commit `9a03c95c69289c89b4ca151378d0efe7ce04c650`; caché actualizado en `index.html` a `20261113-director-permissions-v2`, commit `f6d6c3987448658fd9530f5fdf0b37d62da10e4a`.

### Auditoría adicional de seguridad Supabase — 13 de noviembre de 2026
- Informe completo: `docs/AUDITORIA_SEGURIDAD_SUPABASE_2026-11-13.md` (commit `f28d64acad38357c17eeb7b855e4922a7f7316eb`, actualizado con recuentos precisos en el siguiente commit).
- Confirmado mediante consultas de solo lectura: las 6 tablas del aviso RLS no tienen grants de tabla ni de columna para anon/authenticated; tampoco tienen políticas. Ambos roles carecen de BYPASSRLS y no son superusuarios. No hay tablas public con RLS desactivado.
- Inventario actualizado: 64 funciones SECURITY DEFINER; 43 ejecutables por authenticated, 0 por anon; todas fijan search_path. Cinco RPC expuestas que no mencionan auth.uid() directamente validan titularidad mediante `is_owner(sid)`. El aviso genérico no equivale por sí solo a una vulnerabilidad, pero exige revisión de autorización función por función.
- Sigue pendiente la protección contra contraseñas filtradas. Según documentación Supabase, requiere Pro o superior y se activa en Authentication → Settings → Password security. No hay acción de configuración Auth disponible en esta conexión; no se modificó.
- No se aplicaron cambios a la base de datos ni se creó rama de pruebas: Supabase no tiene ramas de desarrollo activas y crear una puede generar coste. La validación de la migración de directores requiere primero una rama o entorno aislado.
- Cotización consultada para una rama de desarrollo Supabase: 0,01344 USD/hora (recurrente mientras exista). La organización Banquillo está en Free; la rama no copia los datos de producción, solo aplica migraciones. No se ha creado ni se creará sin aceptación expresa del coste.
- La protección Auth frente a contraseñas filtradas requiere Pro o superior según la documentación oficial; la organización actual está en Free, así que no está disponible en el plan vigente.

- Auditoría ampliada: no hay Edge Functions ni objetos/buckets de Storage creados actualmente. Storage tiene RLS activo en las tablas inspeccionadas. Para futuras actas escaneadas se requerirá bucket privado y políticas de acceso por equipo/temporada antes de almacenar archivos.
- Supabase Performance Advisor: 8 índices de claves foráneas ausentes; preparado `supabase/indexar_claves_foraneas_banquillo_20261113.sql` (commit `5de417d3c8ed298b6b4dbabdaf5bc1049bb2e20c`), no aplicado. También hay aviso informativo por `join_attempts` sin PK (11 filas actuales) y un índice no usado en `seasons_meta`; no se cambian sin analizar duplicados y uso real.


### Revisión de solo lectura — 13/11/2026, 16:23 Europe/Madrid
- Se leyó esta hoja de ruta antes de consultar GitHub y Supabase. El último commit de `main` observado al iniciar la revisión fue `77dabd3beaf1c9f39fca2674b25c099f3662b919`, que añadió `docs/INFORME_GENERAL_PROYECTO_BANQUILLO_2026-11-13.md`. No se observaron nuevos commits de código posteriores a los cambios de la mañana. Este apartado es una actualización documental, no una implementación.
- Supabase `dsewztxveqgwhyuyyyoq`: estado `ACTIVE_HEALTHY`, PostgreSQL 17.11; se enumeraron **19 tablas de `public`, todas con RLS activo**, y **29 migraciones remotas**, sin ninguna migración nueva respecto a la auditoría previa. No se hicieron escrituras.
- Security Advisor sigue indicando **6 tablas con RLS sin políticas** y **43 funciones SECURITY DEFINER ejecutables por `authenticated`**; Performance Advisor sigue indicando **8 claves foráneas sin índice de cobertura**, `join_attempts` sin PK y un índice sin uso en `seasons_meta`. Son avisos que requieren clasificación, no prueba automática de explotación. Referencias: [RLS sin políticas](https://supabase.com/docs/guides/database/database-linter?lint=0008_rls_enabled_no_policy), [SECURITY DEFINER](https://supabase.com/docs/guides/database/database-linter?lint=0029_authenticated_security_definer_function_executable), [FK sin índices](https://supabase.com/docs/guides/database/database-linter?lint=0001_unindexed_foreign_keys).
- **Límite de 12 equipos — verificación estática del backend:** se leyó la definición real de `public.banquillo_create_club_team(...)`. Exige autenticación y titularidad/dirección del club, toma un bloqueo transaccional `pg_advisory_xact_lock`, cuenta solo equipos con `archived_at is null` y rechaza la creación si `v_count>=12` mediante `team_limit`. También comprueba nombres duplicados entre equipos activos. Esto **confirma que el límite está codificado en la RPC**, pero no prueba todos los caminos alternativos de inserción ni el comportamiento de la interfaz; quedan pendientes las pruebas con cuentas ficticias y la revisión de permisos de escritura directos.
- **Cobros incompatibles con Fase 1 — reconfirmación de definiciones remotas:** `public.banquillo_create_club(...)` llama a `public.banquillo_charge_management('club',v_id::text,10)`; `public.create_season(...)` llama a `public.banquillo_charge_management('solo_team',p_id,5)`. Es código activo en la base, no una mera referencia antigua en GitHub. Debe retirarse en una migración futura aprobada y probada, conservando la integridad del historial y evitando tocar saldos reales en esta revisión.
- **Notificaciones y registro de cambios:** se revisaron columnas de `banquillo_director_events` (`kind`, `title`, `club_id`, `team_id`, `message_id`, `created_at`) y `banquillo_team_messages` (`kind`, `read_at`, `resolved_at`, `resolution`, entre otras). El esquema permite eventos y estados de lectura/resolución, pero **no muestra campos explícitos de valor anterior y valor nuevo en la tabla de eventos**. Pendiente analizar los triggers/RPC que generan eventos y la posible estructura JSON en `docs`, y comprobar el agrupamiento real de notificaciones en frontend; no se da por completado el registro de cambios.
- **Vinculación del Prebenjamín:** la tabla `banquillo_teams` contiene `season_id` y existe una migración remota `banquillo_vincular_temporadas_existentes_20261111`, pero no se consultaron identificadores ni datos personales y no se ha demostrado que el equipo concreto esté correctamente vinculado. Pendiente prueba funcional segura sin duplicar registros.
- **Seguridad y lanzamiento:** se mantienen sin aplicar las migraciones preparadas de permisos del segundo director e índices. No se ha verificado backup restaurable, aislamiento entre clubes con cuentas ficticias ni flujo completo en navegador. No publicar como validada la versión oficial hasta completar esas comprobaciones.
- **Siguientes pasos:** (P0) backup lógico + restauración verificable fuera de producción; (P0) preparar migración sin cargos de alta y pruebas; (P0) probar permisos/RLS de dos directores y revocación; (P1) auditar rutas alternativas de creación frente al límite de 12, eventos con antes/después y agrupamiento; (P1) comprobar vínculo de temporada del Prebenjamín; (P2) IA, identidad/historial de jugadores y deshacer cambios. Sin cobros ni suscripciones en Fase 1.


### Revisión diaria — 14 de noviembre de 2026 (consultas de solo lectura)

- **GitHub:** el último commit encontrado en `main` antes de esta anotación es `38ce9fba3fa339ce1aac9d895d047776ad96d130` (13/11/2026, actualización documental). No se detectaron commits posteriores de código ni nuevas migraciones.
- **Supabase:** proyecto `dsewztxveqgwhyuyyyoq` en estado `ACTIVE_HEALTHY`, PostgreSQL 17.11; siguen existiendo 19 tablas públicas con RLS activado y 29 migraciones remotas. Security Advisor mantiene seis tablas con RLS sin políticas y 43 RPC SECURITY DEFINER ejecutables por `authenticated`; Performance Advisor mantiene ocho claves foráneas sin índice de cobertura. Los avisos fueron observados el 14/11/2026, sin cambios respecto al 13/11. [RLS sin políticas](https://supabase.com/docs/guides/database/database-linter?lint=0008_rls_enabled_no_policy), [RPC privilegiadas](https://supabase.com/docs/guides/database/database-linter?lint=0029_authenticated_security_definer_function_executable), [índices de FK](https://supabase.com/docs/guides/database/database-linter?lint=0001_unindexed_foreign_keys).
- **Nuevo hallazgo importante de permisos directos:** la consulta `has_table_privilege` para el rol `authenticated` confirma `TRUNCATE=true` en `public.banquillo_clubs` y `public.banquillo_teams`, aunque `INSERT=false` en ambas tablas y `UPDATE=true` en `banquillo_teams`. Las tablas de eventos y mensajes no conceden INSERT/UPDATE/TRUNCATE directos a ese rol. **RLS no restringe TRUNCATE**: debe considerarse un riesgo de autorización que exige corrección prioritaria mediante migración aprobada, con backup verificable y rollback. No se ejecutó TRUNCATE ni se intentó explotación. La existencia del grant no demuestra que un usuario lo haya utilizado.
- **Límite de 12 equipos: defensa adicional confirmada:** además de la RPC `banquillo_create_club_team`, el trigger activo `banquillo_team_guard_trg` ejecuta `public.banquillo_team_guard()` en INSERT y UPDATE de `banquillo_teams`. La función usa bloqueo transaccional, cuenta equipos no archivados y rechaza el alta o desarchivo cuando el club ya tiene 12 activos (`team_limit`); también prohíbe cambiar de club a un equipo existente. Esta defensa reduce el riesgo de eludir el límite por otras rutas SQL ordinarias. No sustituye pruebas concurrentes ni revisión de funciones privilegiadas que puedan alterar triggers.
- **Vinculación de temporadas:** los triggers de actualización `banquillo_block_unsafe_team_relink_trg`, `bq_team_season_link_guard_trg` y `bq_sync_legacy_linked_members_trg` existen. La función de bloqueo evita cambiar `season_id` cuando hay miembros pendientes/activos. La validación de vínculo comprueba titularidad de la temporada y evita que dos equipos activos compartan temporada. **Matiz para revisión:** `banquillo_team_guard()` exige `seasons_meta.owner_id=auth.uid()` al cambiar `season_id`, mientras `banquillo_validate_team_season_link()` admite propietario o director del club como dueño de la temporada. Hay que revisar si esa diferencia impide vincular temporadas a un segundo director en flujos legítimos. No se modificaron vínculos ni datos del Prebenjamín.
- **Registro de cambios:** `banquillo_director_events` solo tiene `id`, `club_id`, `team_id`, `message_id`, `kind`, `title` y `created_at`; no tiene campos de valor anterior/nuevo. Tampoco se detectaron triggers directos sobre `banquillo_clubs` o `banquillo_director_events` que implementen una auditoría general. Sigue pendiente definir un registro seguro de cambios con antes/después, autor, acción y alcance; no se da por implementado.
- **Pruebas:** solo inspección de catálogo SQL, definiciones de funciones, políticas y privilegios; sin pruebas de navegador, sin cuentas ficticias ejecutadas y sin verificación de restauración. No se alteró la base de datos, no se ejecutaron migraciones ni se modificaron permisos. La única escritura de esta revisión es documental en GitHub.
- **Próximos pasos (prioridad):** P0 crear y comprobar backup lógico restaurable; preparar corrección mínima de grants TRUNCATE de `authenticated` en tablas de negocio y probar que no rompe RPC; retirar cargos de Silbatos en altas; validar aislamiento entre clubes y permisos del segundo director. P1 confirmar vinculación del Prebenjamín, pruebas del límite de 12, notificaciones agrupadas y auditoría antes/después. P2 mantener IA, historial/identidad de jugadores entre categorías y deshacer cambios fuera de Fase 1. No introducir cobros ni suscripciones.


### Revisión diaria — 15 de noviembre de 2026 (solo lectura)

- **GitHub `main`:** último commit previo a esta revisión `067857af121dfc8f7a5dbb20538b644517a676f4` (14/11/2026, documentación). No se detectaron nuevos commits de código desde la revisión anterior. Documento consultado antes de auditar; esta entrada es únicamente documental.
- **Supabase `dsewztxveqgwhyuyyyoq`:** `ACTIVE_HEALTHY`, PostgreSQL 17.11; 19 tablas públicas con RLS activo y 29 migraciones remotas, sin cambios detectados. Security Advisor: seis tablas sin políticas RLS y 43 funciones SECURITY DEFINER ejecutables por `authenticated`. Performance Advisor: ocho claves foráneas sin índices, `join_attempts` sin PK y un índice no usado. Observado el 15/11/2026. [Aviso RLS](https://supabase.com/docs/guides/database/database-linter?lint=0008_rls_enabled_no_policy), [aviso funciones privilegiadas](https://supabase.com/docs/guides/database/database-linter?lint=0029_authenticated_security_definer_function_executable), [índices de FK](https://supabase.com/docs/guides/database/database-linter?lint=0001_unindexed_foreign_keys).
- **Hallazgo nuevo P0 — `TRUNCATE` también concedido a `anon`:** inventario de permisos mediante `has_table_privilege` (solo SELECT al catálogo) confirma que **`anon` y `authenticated`** tienen `TRUNCATE` sobre `banquillo_club_directors`, `banquillo_clubs` y `banquillo_teams`. `authenticated` también lo tiene sobre `banquillo_club_settings` y `banquillo_team_staff`; `anon` no lo tiene en estas dos últimas. En total, cinco tablas afectadas para `authenticated` y tres para `anon`. **RLS no se aplica a TRUNCATE.** Este es un riesgo de permisos de tabla de mayor alcance que el documentado el 14/11, porque afecta incluso al rol anónimo; no se ejecutó TRUNCATE ni se probó explotación. Corregir con prioridad, pero solo tras backup restaurable, plan de rollback, revisión de dependencias y autorización explícita para cambiar producción.
- **Otros privilegios directos que requieren revisión:** `authenticated` tiene INSERT y UPDATE sobre `banquillo_club_settings` y `docs`, y UPDATE sobre `banquillo_teams`. Esto no implica acceso indiscriminado a filas, pues RLS sí se aplica a INSERT/UPDATE; comprobar políticas y casos de negocio antes de decidir cambios.
- **RPC relevantes:** `banquillo_create_club`, `banquillo_create_club_team`, `create_season` y `can_edit` siguen ejecutables por `authenticated` y son SECURITY DEFINER. Los triggers `banquillo_team_guard` y `banquillo_validate_team_season_link` no son ejecutables directamente por ese rol. Esta comprobación no certifica que las RPC estén libres de fallos.
- **Fase 1:** el límite de 12 equipos continúa respaldado por RPC y trigger según revisión previa, sin pruebas de concurrencia nuevas. No se ha probado registro de cambios con valores anterior/nuevo, notificaciones agrupadas, permisos del segundo director ni vinculación del Prebenjamín. Siguen pendientes los cobros activos de Silbatos en altas, incompatibles con la Fase 1 sin pagos.
- **Pruebas y cambios:** no se crearon cuentas ni datos ficticios, no se ejecutaron pruebas de navegador ni restauraciones; no se ejecutaron migraciones, cambios de ACL, políticas o datos de producción. La única escritura prevista es esta actualización documental en GitHub.
- **Siguientes pasos:** P0 preparar backup lógico y restauración verificable; diseñar corrección mínima de `TRUNCATE` para `anon` y `authenticated` en las cinco tablas, con rollback y pruebas de RPC; retirar cargos de alta; validar aislamiento y permisos de ambos directores. P1 registro antes/después, agrupación de avisos y vinculación del Prebenjamín sin duplicados. P2 mantener IA, historial de jugadores entre categorías y deshacer cambios fuera de Fase 1. No introducir cobros ni suscripciones.


### Revisión diaria — 16 de noviembre de 2026 (auditoría de solo lectura)

- **GitHub `main`:** documento vivo leído antes de las comprobaciones. Último commit previo a esta revisión: `aaa506ec93e9712181de07334b47d98b35f2202b` (15/11/2026, solo documentación). No se encontraron commits nuevos de código desde la revisión anterior. Se inspeccionaron además `js/store.js` y `clubes.html`; esa lectura aislada no certifica notificaciones agrupadas, auditoría antes/después ni funcionamiento de navegador.
- **Supabase `dsewztxveqgwhyuyyyoq`:** `ACTIVE_HEALTHY`, PostgreSQL 17.11; 19 tablas públicas, todas con RLS activado, y 29 migraciones registradas. Security Advisor sigue notificando seis tablas con RLS sin políticas y 43 funciones SECURITY DEFINER ejecutables por `authenticated`; Performance Advisor sigue notificando ocho FK sin índice, `join_attempts` sin PK y un índice sin uso. Observado el 16/11/2026. [RLS sin políticas](https://supabase.com/docs/guides/database/database-linter?lint=0008_rls_enabled_no_policy), [funciones privilegiadas](https://supabase.com/docs/guides/database/database-linter?lint=0029_authenticated_security_definer_function_executable), [índices de FK](https://supabase.com/docs/guides/database/database-linter?lint=0001_unindexed_foreign_keys).
- **Confirmación independiente del riesgo P0 de permisos `TRUNCATE`:** consulta de catálogo con `has_table_privilege` confirmó otra vez que `anon` y `authenticated` tienen `TRUNCATE` en `banquillo_club_directors`, `banquillo_clubs` y `banquillo_teams`; `authenticated` también lo tiene en `banquillo_club_settings` y `banquillo_team_staff`. Son cinco tablas para `authenticated` y tres para `anon`. RLS no controla `TRUNCATE`. No se intentó usar el privilegio, por lo que se confirma el grant, no su explotación por un cliente externo. Requiere corrección prioritaria aprobada y respaldada.
- **Fase 1, cargos de alta: verificación de código remoto:** consulta de definiciones `pg_get_functiondef` confirmó que `banquillo_create_club` y `create_season` todavía llaman a `banquillo_charge_management`. No se ejecutaron las RPC ni se modificaron saldos. Su eliminación de los flujos de alta sigue siendo P0 para Fase 1 sin cobros ni suscripciones.
- **Límite de equipos:** las definiciones remotas de `banquillo_create_club_team` y `banquillo_team_guard` contienen comprobaciones relacionadas con 12 equipos, coherentes con la auditoría detallada del 14/11. No se ejecutaron pruebas de inserción ni concurrencia.
- **Backups del ordenador doméstico:** el usuario comunicó haber preparado un archivo cifrado con 7-Zip y pruebas de restauración locales el 14/11. **No se ha podido inspeccionar desde esta ejecución el archivo físico ni sus registros de restauración**; por tanto, no se debe marcar la copia como verificada por esta auditoría. Antes de modificar producción, comprobar existencia, integridad, contenido, restauración recuperable y procedimiento de rollback. No pedir ni publicar contraseñas.
- **Pendientes Fase 1:** permisos y aislamiento de ambos directores; registro de cambios con valor anterior/nuevo; notificaciones agrupadas; vinculación del Prebenjamín sin duplicados; validación de límite de 12 equipos con datos ficticios. Posteriores a Fase 1: avisos IA, identidad/historial de jugadores entre categorías y deshacer cambios.
- **Cambios y pruebas:** únicamente consultas de solo lectura en Supabase y revisión de archivos GitHub; no hubo cambios de datos, ACL, RLS, migraciones ni pruebas de navegador. Esta anotación es documental. **Próximos pasos:** P0 verificar backup/restauración, preparar plan mínimo de revocación de TRUNCATE con rollback y validar las RPC, eliminar cargos de alta mediante cambio autorizado; P1 completar pruebas de los flujos de Fase 1 con cuentas ficticias. No publicar como certificada la web.


### Revisión diaria — 17 de noviembre de 2026 (auditoría de solo lectura)

- **GitHub `main`:** documento vivo consultado antes de revisar. Último commit anterior a esta revisión: `056d42df6ab3edf8a14997e3b6e31543d62e70c5` (16/11/2026; exclusivamente documentación). No se encontraron commits nuevos de código ni nuevas migraciones en GitHub desde la revisión anterior. Se inspeccionó además `clubes.html`; la lectura del HTML no sustituye una prueba funcional.
- **Supabase `dsewztxveqgwhyuyyyoq`:** proyecto `ACTIVE_HEALTHY`, PostgreSQL 17.11. Se observan 19 tablas públicas, todas con RLS habilitado, 25 políticas RLS y 29 migraciones remotas registradas. No se aplicó ninguna migración ni cambio de datos, permisos o políticas.
- **Seguridad, riesgo P0 persistente:** consulta `SELECT` a catálogo de permisos confirma que `anon` y `authenticated` tienen `TRUNCATE` en `banquillo_clubs`, `banquillo_teams` y `banquillo_club_directors`; `authenticated` además en `banquillo_club_settings` y `banquillo_team_staff`. RLS no protege `TRUNCATE`. Es una concesión de permisos constatada, **no** una explotación probada. No se intentó ejecutar `TRUNCATE`.
- **Asesores consultados el 17/11:** Security Advisor mantiene seis tablas con RLS sin políticas y 43 funciones `SECURITY DEFINER` ejecutables por `authenticated`; Performance Advisor mantiene ocho FK sin índice, `join_attempts` sin PK y un índice no usado en `seasons_meta`. Las seis tablas sin políticas deben evaluarse junto con sus ACL, no abrirse automáticamente. Referencias: [RLS sin políticas](https://supabase.com/docs/guides/database/database-linter?lint=0008_rls_enabled_no_policy), [SECURITY DEFINER](https://supabase.com/docs/guides/database/database-linter?lint=0029_authenticated_security_definer_function_executable), [FK sin índice](https://supabase.com/docs/guides/database/database-linter?lint=0001_unindexed_foreign_keys).
- **Fase 1, cobros:** `pg_get_functiondef` sigue mostrando llamada a `banquillo_charge_management` dentro de `banquillo_create_club` y `create_season`. No se ejecutaron esas funciones. Los cargos siguen siendo incompatibles con Fase 1 sin cobros ni suscripciones.
- **Fase 1, límite de 12 equipos:** definiciones de `banquillo_create_club_team` y `banquillo_team_guard` contienen la comprobación del límite. No se ha probado la concurrencia ni el flujo completo con datos ficticios.
- **Nuevo detalle de auditoría de cambios:** la tabla `banquillo_director_events` contiene `id, club_id, team_id, message_id, kind, title, created_at`, pero **no tiene columnas explícitas para valor anterior y valor nuevo**. En el inventario de triggers de las tablas inspeccionadas no aparece un trigger sobre `banquillo_clubs` o `banquillo_director_events`; los triggers observados sobre `banquillo_teams` protegen vinculación, límites y sincronización, no acreditan un registro genérico de cambios. Esto **no demuestra** que no exista auditoría en otros documentos, JSON o RPC: queda pendiente inspeccionar todas las rutas de escritura y diseñar/verificar un registro antes/después. Prioridad P1.
- **Nuevo detalle de notificaciones:** `banquillo_team_messages` dispone de campos de remitente, destinatario, tipo, partido, lectura y resolución; `banquillo_director_events` permite relacionar un evento con un mensaje. Las RPC `banquillo_send_team_message` y `banquillo_mark_message_read` existen. La existencia de estas estructuras **no verifica** que los avisos estén agrupados por equipo/semana, que funcionen en el navegador ni que su autorización sea correcta. Prioridad P1.
- **Prebenjamín existente:** no se consultaron filas con nombres ni otros datos personales. Sigue pendiente una prueba segura de vinculación de temporada y equipo sin duplicados, usando identificadores no sensibles o datos ficticios.
- **Copias de seguridad:** sigue sin poder verificarse desde esta ejecución el archivo cifrado de 7-Zip guardado en el ordenador doméstico ni una restauración actual. No dar por validado el rollback solo por su existencia declarada.
- **Trabajo realizado:** lectura de GitHub y consultas `SELECT` a metadatos de Supabase; no hubo cambios de código, datos, migraciones, RLS ni ACL. Única escritura: esta anotación documental. No hubo pruebas de navegador ni despliegue verificado; no se certifica la web oficial.
- **Siguientes pasos:** P0 comprobar copia recuperable y rollback, preparar corrección mínima de `TRUNCATE` y retirada de cargos con autorización previa; P1 probar permisos de ambos directores, trazabilidad anterior/nuevo, agrupación de avisos, límite de 12 y vinculación del Prebenjamín. P2 mantener IA, identidad/historial entre categorías y deshacer cambios fuera de Fase 1.


### Revisión diaria — 18 de noviembre de 2026 (solo lectura)

- **GitHub `main`:** último commit anterior a esta revisión `c3dc20051d31d204340479f10c1510377d1d4313` (17/11/2026, exclusivamente documental). Los ocho commits recientes consultados son documentales; no se observan commits nuevos de código desde la revisión anterior. Documento vivo consultado antes de trabajar.
- **Supabase oficial:** proyecto `dsewztxveqgwhyuyyyoq` `ACTIVE_HEALTHY`, PostgreSQL 17.11, 19 tablas públicas con RLS activo, 25 políticas y 29 migraciones registradas; sin Edge Functions desplegadas. No se han ejecutado migraciones ni escrituras en producción durante esta revisión.
- **Security Advisor (18/11):** persisten seis tablas con RLS sin políticas (`banquillo_club_codes`, `banquillo_management_charges`, `banquillo_management_wallet`, `banquillo_team_codes`, `join_attempts`, `seasons_meta`) y 43 funciones SECURITY DEFINER ejecutables por `authenticated`. El aviso no demuestra por sí mismo exposición de filas; revisar ACL y rutas RPC. Referencias: https://supabase.com/docs/guides/database/database-linter?lint=0008_rls_enabled_no_policy y https://supabase.com/docs/guides/database/database-linter?lint=0029_authenticated_security_definer_function_executable.
- **Performance Advisor (18/11):** ocho FK sin índice de cobertura, `join_attempts` sin PK y `seasons_meta_owner_id_idx` sin uso observado. No se han creado ni eliminado índices. Referencia: https://supabase.com/docs/guides/database/database-linter?lint=0001_unindexed_foreign_keys.
- **Bloqueo P0 vigente:** la auditoría del 17/11 ya documentó grants `TRUNCATE` a roles de API en tablas de clubes, equipos y directores; hoy no se ha realizado prueba destructiva ni corrección de permisos. RLS no restringe `TRUNCATE`. Exigir respaldo de producción restaurable, rollback probado y autorización explícita antes de revocar permisos. El respaldo `RESPALDO-LOCAL.dump` generado en Docker el 18/11 fue comprobado con `pg_restore --list`, pero **no acredita una restauración ni una copia de la base oficial**.
- **Diagnóstico del script local:** `Banquillo-SCRIPT-MAESTRO-DE-CIERRE.ps1` se detuvo en la fase 6/12 con «No se encuentra la propiedad 'firma'» al procesar una RPC ausente; las fases previas y el respaldo local se ejecutaron. Se requiere corregir el tratamiento de resultados vacíos bajo `Set-StrictMode` y repetir la auditoría. No interpretar la interrupción como fallo de PostgreSQL ni como prueba de que la web funciona.
- **Fase 1:** continúan pendientes las pruebas con datos ficticios del límite de 12 equipos, permisos equivalentes de ambos directores, registro con valor anterior/nuevo, notificaciones agrupadas y vinculación sin duplicados del Prebenjamín existente. Los cargos de alta identificados en `banquillo_create_club` y `create_season` siguen siendo un bloqueo funcional documentado: **no introducir cobros ni suscripciones en esta fase**. No se ha probado el navegador ni se han creado cuentas ficticias en producción.
- **Siguientes pasos:** (P0) verificar respaldo y restauración de producción en entorno aislado; diseñar revocación mínima de `TRUNCATE` y retirada de cargos de alta, sin aplicarlas hasta autorización; (P1) completar pruebas de aislamiento, directores, límite, auditoría antes/después, agrupación de avisos y vínculo de temporada; (P2) mantener avisos IA, identidad/historial entre categorías y deshacer cambios en fases posteriores. No se modificaron código, tablas, datos, políticas, ACL ni migraciones; única escritura prevista: esta anotación documental.


## Revisión de continuidad — 19 de noviembre de 2026

- **GitHub main:** el commit más reciente observado al iniciar esta revisión es `93d5b900ab893ea0a63cdccbd2a2ae187a5c5be1` (18-11-2026, actualización documental). Los ocho commits más recientes consultados son documentales; no se ha identificado un nuevo commit de código en esa ventana. No confundir la candidata local del ordenador con la rama `main`: la portada cinematográfica y los cambios locales pendientes de commit no están acreditados como publicados. La lectura actual de `index.html` en `main` conserva la portada anterior y referencias de estilos de 12-11.
- **Supabase:** proyecto `dsewztxveqgwhyuyyyoq` en estado `ACTIVE_HEALTHY`, PostgreSQL 17.11, región Frankfurt. La lista remota conserva **29 migraciones** (última `20261111212457`, limpieza de reservas al cambiar equipo). La consulta de políticas confirma **25 políticas RLS**; no se observó ninguna política nueva frente al inventario anterior. Una consulta de privilegios confirma que `anon` aún dispone de **TRUNCATE en 3 tablas públicas**: hallazgo de seguridad prioritario ya documentado, sin ejecutar TRUNCATE ni ninguna operación de escritura. La primera consulta de inventario falló por usar una columna inexistente (`information_schema.tables.row_security`); no se presenta como resultado válido.
- **Fase 1:** no se acredita hoy la finalización de permisos equivalentes de directores, límite de 12 equipos aplicado y probado en servidor, auditoría con valores anterior/nuevo, notificaciones agrupadas ni vinculación del Prebenjamín. No confundir existencia de tablas y RPC con pruebas funcionales satisfactorias. Se mantiene fuera de alcance la implementación de cobros y suscripciones, aunque existan cargos heredados de Silbatos pendientes de separar.
- **Bloqueos:** sigue sin constar restauración verificada de un backup integral en entorno aislado; tampoco pruebas reales de navegador ni de aislamiento entre dos clubes ficticios. Priorizar copia/rollback, revisión de grants TRUNCATE y default ACL, pruebas de permisos de director, y comparación de candidata local con main antes de cualquier publicación.
- **Próximas fases:** conservar avisos de IA, identidad/historial de jugadores entre categorías y deshacer cambios en la hoja de ruta posterior.
- **Cambios de esta revisión:** únicamente esta anotación documental; **ningún cambio de código funcional, migración, permisos, políticas o datos de producción**. No se ejecutaron pruebas funcionales ni se afirmó que la web esté operativa.


## Revisión diaria — 20 de noviembre de 2026 (solo lectura)

- **GitHub main:** HEAD previo `9741c1a9e6c54d59493cd8d67ce0eff21e205235` (19/11, documentación). Los seis commits más recientes consultados son documentales; no se identificó un commit nuevo de código en esa ventana. Documento vivo leído antes de la auditoría.
- **Supabase oficial:** 19 tablas públicas con RLS activado y 29 migraciones registradas; última `20261111212457`. En la consulta actual se observan `profiles=3`, `seasons_meta=2`, `season_members=2`, `docs=54`, `join_attempts=11`, `banquillo_clubs=1`, `banquillo_teams=1`, `banquillo_team_staff=1`, `banquillo_club_seasons=1` y `banquillo_management_charges=1`. Son recuentos agregados del conector, sin consultar datos personales. Frente a la fotografía del 9/11 hay actividad de datos, pero **no se puede atribuir a una operación o usuario concreto**, ni afirmar que ocurrió hoy. No se detectaron migraciones nuevas frente a la revisión anterior.
- **Seguridad P0 sin resolver:** consulta de grants confirmó `TRUNCATE` para `anon` y `authenticated` en `banquillo_club_directors`, `banquillo_clubs` y `banquillo_teams`; también para `authenticated` en `banquillo_club_settings` y `banquillo_team_staff`. RLS no restringe TRUNCATE. Es un privilegio observado, no una explotación demostrada. El Security Advisor sigue mostrando seis tablas con RLS sin políticas y 43 funciones SECURITY DEFINER ejecutables por `authenticated`. [RLS sin políticas](https://supabase.com/docs/guides/database/database-linter?lint=0008_rls_enabled_no_policy); [funciones privilegiadas](https://supabase.com/docs/guides/database/database-linter?lint=0029_authenticated_security_definer_function_executable).
- **Fase 1:** hay tablas de clubes y equipos, pero no se acreditan pruebas completas del límite de 12, permisos equivalentes de dos directores, auditoría con valores anterior/nuevo, avisos agrupados ni vinculación segura del Prebenjamín. No se implementan cobros ni suscripciones; las llamadas heredadas de cargos de alta documentadas anteriormente siguen pendientes de corrección autorizada. IA, identidad/historial entre categorías y deshacer cambios permanecen en fases posteriores.
- **Alcance y pruebas:** se consultaron commits, catálogo de tablas, migraciones, avisos y grants; no se ejecutaron escrituras SQL, migraciones, cambios RLS/ACL, pruebas con cuentas ni pruebas de navegador. No se ha certificado la web. Esta actualización es exclusivamente documental.
- **Siguiente paso P0:** verificar respaldo restaurable de producción y rollback; preparar revocación mínima de grants TRUNCATE y retirada de cargos de alta para aprobación antes de aplicar cambios. P1: probar con datos ficticios aislamiento, roles, límite de 12, trazabilidad antes/después, notificaciones y vinculación sin duplicados.


## Analista Banquillo — revisión del 22 de noviembre de 2026 (16:46, Europe/Madrid)

**Fuentes y alcance:** lectura de `main` en GitHub, inventario de Supabase `dsewztxveqgwhyuyyyoq`, asesores de seguridad/rendimiento, consulta SQL de metadatos y solicitud de acceso a la URL oficial `https://banquilloentrenador.vercel.app/`. No se ejecutaron pruebas de usuario, operaciones destructivas ni cambios de configuración.

### Datos comprobados y comparación con 21/11
- **GitHub:** HEAD `2f922be5ee9b2ad1751431bfd7fe53daef0d0e86` (20/11, documentación) antes de esta actualización. No se observan nuevos commits funcionales ni despliegues acreditados por GitHub.
- **Supabase:** 19 tablas públicas con RLS activo, 25 políticas y 43 funciones `SECURITY DEFINER` ejecutables por `authenticated`. Los recuentos agregados de las tablas consultadas coinciden con el inventario del 20/11; no representan visitas ni usuarios activos.
- **CAMBIO RELEVANTE:** el historial contiene ahora **30 migraciones** frente a las 29 anteriores. La nueva es `20261122114719_privilegios_cliente_candidata` (nombre mostrado por el conector: `privilegios_cliente_candidata`). Se observó en la base, pero no se atribuye su ejecución a esta revisión ni se certifica todavía el contenido completo de la migración.
- **Seguridad — hallazgo P0 anterior:** una consulta directa de `pg_class` + `has_table_privilege` sobre **todas las tablas públicas** devolvió **cero tablas con permiso efectivo TRUNCATE para `anon` o `authenticated`**. También se observaron cero grants TRUNCATE en `information_schema.role_table_grants`. Esto supone una **mejora verificable respecto al 20/11** y permite marcar el hallazgo concreto de permisos TRUNCATE en tablas públicas como **resuelto en la instantánea actual**; no demuestra por sí solo que todos los riesgos de privilegios, RPC o permisos futuros estén corregidos. No se intentó ejecutar TRUNCATE.
- **Seguridad — pendientes:** el asesor sigue mostrando seis tablas con RLS activado sin políticas (INFO) y 43 funciones SECURITY DEFINER invocables por usuarios autenticados (WARN). Las tablas sin políticas no implican exposición automática; las funciones requieren revisión de autorización individual. [RLS sin políticas](https://supabase.com/docs/guides/database/database-linter?lint=0008_rls_enabled_no_policy); [funciones privilegiadas](https://supabase.com/docs/guides/database/database-linter?lint=0029_authenticated_security_definer_function_executable).
- **Rendimiento:** sin métricas de latencia ni Core Web Vitals. El asesor señala ocho claves foráneas sin índice, `join_attempts` sin clave primaria y un índice no usado. [Índices FK](https://supabase.com/docs/guides/database/database-linter?lint=0001_unindexed_foreign_keys).
- **Disponibilidad pública:** se intentó consultar `https://banquilloentrenador.vercel.app/`, pero la herramienta no pudo recuperar la página. Estado **NO VERIFICADO**, no «caída». No se ha comprobado HTTP, HTML renderizado, autenticación ni flujos en navegador.
- **Despliegues, errores y analítica:** no se consultaron registros de despliegue Vercel, logs de ejecución ni una fuente de analítica autorizada. No hay métricas verificadas de uptime, visitas, errores o rendimiento. No se infieren a partir de tablas de negocio.

### Incidencias y acciones recomendadas
1. **P0 — Resuelto en la instantánea de permisos:** TRUNCATE ya no aparece concedido a roles cliente en tablas públicas. Revisar la nueva migración y default privileges para evitar regresiones; mantener la exigencia de backup restaurable y rollback antes de nuevos cambios de producción.
2. **P1 — Abierto:** auditar las 43 funciones SECURITY DEFINER, comprobar sus validaciones de rol y pertenencia a club, y verificar las seis tablas sin políticas junto a sus grants.
3. **P1 — Abierto, Fase 1:** probar con datos ficticios el límite de 12 equipos (incluida concurrencia), igualdad de permisos entre dos directores, registro de valor anterior/nuevo, notificaciones agrupadas y vinculación del Prebenjamín existente sin duplicar ni alterar datos.
4. **P1 — Abierto:** revisar cargos heredados en creación de club/temporada; no implementar cobros ni suscripciones en Fase 1.
5. **P2 — Pendiente:** pruebas de navegador y revisión de despliegue oficial; incorporar analítica autorizada solo cuando exista. Mantener para fases posteriores avisos IA, identidad/historial de jugadores entre categorías y deshacer cambios.

**Trabajo de esta revisión:** consultas de solo lectura y esta actualización documental. No se modificaron código, datos, RLS, ACL ni migraciones; no se publicaron despliegues ni se certificó funcionamiento de la web.


## Analista Banquillo — revisión del 23 de noviembre de 2026 (16:56, Europe/Madrid)

**Fuentes y pruebas:** lectura del documento maestro y commits recientes de GitHub `main`; catálogo de tablas, historial de migraciones, asesor de seguridad y SQL de metadatos de Supabase; intento de acceso web a la URL oficial https://banquilloentrenador.vercel.app/. Solo lectura en producción. No se probaron cuentas ni flujos de navegador.

- **GitHub:** último commit observado antes de esta anotación: `63db4f6ebaacf19d9d6879a6103669f9842437e7` (22/11, solo documentación). No se observaron nuevos commits funcionales; no se consultaron despliegues Vercel.
- **Supabase:** 19 tablas públicas, todas con RLS activado; 25 políticas; 30 migraciones, última `20261122114719_privilegios_cliente_candidata`. **Sin nuevas migraciones respecto al 22/11.** Recuentos agregados actuales: `profiles` 3, `seasons_meta` 2, `season_members` 2, `docs` 54, `join_attempts` 11; otras tablas mantienen sus recuentos observados. Son filas de negocio, **no métricas de visitas**. No se atribuye este cambio de recuentos a un commit ni se inspeccionan datos personales.
- **Seguridad P0 resuelta en el estado comprobado:** consulta SQL de privilegios devuelve **0 tablas públicas con TRUNCATE efectivo** para `anon` o `authenticated`, consistente con ayer. No se intentó ejecutar operaciones destructivas.
- **Seguridad P1 pendiente:** 43 funciones `SECURITY DEFINER` ejecutables por `authenticated` y seis tablas con RLS habilitado sin políticas, sin variación respecto a ayer. Son avisos para revisar individualmente, no brechas confirmadas. Referencias: https://supabase.com/docs/guides/database/database-linter?lint=0029_authenticated_security_definer_function_executable y https://supabase.com/docs/guides/database/database-linter?lint=0008_rls_enabled_no_policy.
- **Disponibilidad pública:** se intentó abrir https://banquilloentrenador.vercel.app/ y la herramienta no pudo recuperarla. **NO VERIFICADO**, no se declara caída ni funcionamiento correcto. **Despliegues, errores, uptime, rendimiento y analítica de usuarios:** no disponibles en esta revisión; no se inventan cifras.
- **Fase 1:** siguen sin pruebas funcionales verificadas el máximo inicial de 12 equipos por club, permisos equivalentes de dos directores, auditoría de valores anterior/nuevo, avisos agrupados y vinculación del Prebenjamín sin alterar registros. Las tablas de clubes/equipos existen, pero su presencia no prueba estos flujos. Sin cobros ni suscripciones nuevos. IA, identidad/historial entre categorías y deshacer cambios permanecen en fases posteriores.

**Prioridades:** P1 auditar autorización de RPC privilegiadas y aislamiento entre clubes; P1 preparar pruebas con datos ficticios para los cinco requisitos de Fase 1; P1 revisar contenido de la migración de privilegios y respaldos/rollback antes de cualquier cambio futuro; P2 comprobar el despliegue y obtener métricas de Vercel autorizadas. **Estado de incidencias:** TRUNCATE resuelto en instantánea; RPC/RLS, Fase 1 y validación web abiertos. **Trabajo realizado:** solo consultas y anotación documental, sin código funcional, DDL, permisos, políticas ni datos modificados.


## 15. Revisión de continuidad — 10 de diciembre de 2026 (solo lectura)

### 15.1 GitHub y documentación
- Se leyó este documento antes de la revisión. El documento todavía recoge como URL de publicación la antigua GitHub Pages; la URL oficial confirmada por el usuario es https://banquilloentrenador.vercel.app/. Se deja constancia de la discrepancia; no se ha cambiado el texto histórico de secciones anteriores para no borrar el contexto de despliegues pasados.
- Los ocho commits más recientes devueltos por la búsqueda de commits en el repositorio incluyen como más reciente `f9c48b44869261a425bdf8a4effc12f8120bb0c1`, cuyo mensaje añade el README y guía de inicio local. Los siguientes resultados son actualizaciones documentales de noviembre. No se detectó en esta consulta un commit posterior a ese README. El diff del README solo documenta funciones y arranque local; no es evidencia de una nueva entrega funcional.
- Se ha contrastado la rama `main` y la hoja de ruta. No se ha inspeccionado todo el diff histórico de los ocho commits ni se ha probado el frontend en navegador.
- La URL oficial se intentó abrir desde la herramienta de navegación y devolvió un error interno/no accesible. Estado: **no verificado**, no se declara caída.

### 15.2 Supabase — estado vivo de solo lectura
- Proyecto consultado: `dsewztxveqgwhyuyyyoq`. El listado devuelve **19 tablas públicas y las 19 tienen RLS habilitado**.
- Se registran **29 migraciones remotas**; la más reciente del listado es `20261122114719_privilegios_cliente_candidata`. No se aplicaron migraciones en esta revisión.
- El catálogo devuelve **25 políticas RLS** y el Security Advisor mantiene **6 tablas con RLS sin políticas**: `banquillo_club_codes`, `banquillo_management_charges`, `banquillo_management_wallet`, `banquillo_team_codes`, `join_attempts` y `seasons_meta`. La ausencia de políticas no equivale por sí sola a exposición: se debe contrastar con ACL y rutas RPC.
- El Security Advisor devuelve **43 funciones SECURITY DEFINER ejecutables por authenticated**, **0 avisos de funciones SECURITY DEFINER ejecutables por anon** y el aviso WARN de protección de contraseñas filtradas desactivada. No se revocaron permisos ni se alteró Auth.
- Consulta directa de privilegios: no se encontraron tablas públicas con privilegio TRUNCATE para los roles `anon` o `authenticated` en el momento de esta revisión. Es una comprobación de catálogo; no prueba ausencia de otros riesgos de autorización.
- Performance Advisor: **8 claves foráneas sin índice de cobertura**, `join_attempts` sin clave primaria y un índice no usado observado en `seasons_meta`. Health Advisor: sin avisos en la respuesta consultada. Son avisos INFO de rendimiento, no fallos funcionales demostrados.
- Las tablas de Fase 1 existen: clubes, directores, equipos, códigos, personal técnico, temporadas de club, configuración, mensajes, eventos de dirección, miembros de equipo y planificador. Los recuentos devueltos por el listado son agregados y no se consultaron nombres ni datos de menores.

### 15.3 Validación funcional de Fase 1
- **Límite de 12 equipos:** la definición viva de `banquillo_create_club_team` valida permisos de propietario/director, adquiere un bloqueo transaccional por club y rechaza el alta al alcanzar 12 equipos activos. El trigger `banquillo_team_guard` vuelve a comprobar el límite al insertar/reactivar un equipo y utiliza bloqueo transaccional. Esto confirma la defensa en código SQL, pero no sustituye una prueba concurrente de extremo a extremo.
- **Auditoría anterior/nuevo:** `banquillo_director_events` contiene únicamente `id, club_id, team_id, message_id, kind, title, created_at`; no contiene columnas explícitas de campo, valor anterior y valor nuevo, ni actor identificable en esa tabla. El requisito de auditoría completa no está acreditado.
- **Mensajería/notificaciones:** existen `banquillo_team_messages` y RPC de envío/marcado como leído. La función de envío crea mensajes individuales para miembros con rol editor de la temporada y evita duplicar determinados avisos de acta no resueltos. No se ha demostrado un centro de notificaciones agrupadas con contador/estado de lectura por usuario y agrupación requerida. No darlo por completado.
- **Cobros fuera de alcance:** la definición viva de `banquillo_create_club` todavía llama a `banquillo_charge_management('club', ..., 10)`. Es incompatible con el alcance acordado de Fase 1 sin cobros ni suscripciones. No se ejecutó la función ni se alteraron saldos. Debe prepararse una corrección y pruebas aisladas, pero no aplicarse en producción sin autorización explícita y backup/rollback.
- **Vinculación del Prebenjamín:** no se inspeccionaron filas ni identificadores de menores. La existencia de columnas y migraciones de vinculación no demuestra que el equipo concreto esté vinculado correctamente. Sigue pendiente una verificación controlada sin mostrar ni modificar datos personales.
- No se ejecutaron pruebas de navegador, cuentas ficticias, concurrencia, restauración ni flujos completos. Las definiciones SQL fueron leídas, no ejecutadas.

### 15.4 Analista Banquillo
- Vercel devuelve el despliegue de producción `HdZaBxuLhe5MdPHjvXux2Tw2Vgp9` en estado **READY**, creado el 22-11-2026. Esto no demuestra disponibilidad funcional actual ni que las rutas autenticadas funcionen.
- Disponibilidad HTTP de la URL oficial: **no verificada**.
- Visitas, usuarios activos, errores de runtime y métricas de rendimiento: **no disponibles en esta revisión**.
- Comparación con el último estado documentado: el documento no recogía estas consultas del 10-12; no hay una serie diaria verificable de tráfico o rendimiento. Los indicadores del esquema y avisos se actualizan aquí con el resultado vivo, sin inferir tendencias no medidas.

### 15.5 Resultado, límites y próximos pasos
- Trabajo efectuado: lectura previa del documento, consulta de commits, lectura del diff del README, inventario de tablas/migraciones, consultas SQL de catálogo y definiciones de funciones relevantes, Security/Performance/Health Advisors y consulta del último despliegue.
- Sin cambios de código funcional, datos, migraciones, permisos, políticas o configuración de producción. Esta entrada es la única modificación prevista en este bloque.
- Prioridades: (P0) preparar eliminación de cargos de alta para cumplir el alcance sin cobros, con pruebas aisladas y aprobación antes de producción; (P1) diseñar auditoría con actor/campo/antes/después; (P1) completar notificaciones agrupadas; (P1) probar el límite de 12 bajo concurrencia y el aislamiento entre clubes; (P1) verificar vinculación del equipo existente sin leer ni exponer datos personales; (P1) auditar las 43 funciones y resolver el aviso de Auth tras evaluar impacto; (P2) revisar índices INFO y completar prueba de restauración.
- Se mantienen fuera de Fase 1 los cobros/suscripciones, avisos de IA, identidad e historial de jugadores entre categorías y deshacer cambios. La hoja de ruta posterior conserva estos tres últimos elementos.


## 16. Revisión diaria — 11 de diciembre de 2026

### 16.1 GitHub: sincronización reciente de interfaz en main
- Se leyó la hoja de ruta antes de iniciar la revisión.
- El último commit de `main` es `0a8231a1707e83552e15764b40fe21a98bc14980` (11-12-2026, mensaje: sincronización del repositorio con la versión publicada). Su padre es `4bf57a5d1b3e348259908fb587c80443afcd530b`.
- El commit modifica/añade archivos de portada, interfaz, autenticación, vistas, instalación PWA, accesibilidad, demostraciones y herramientas de desarrollo. El diff consultado declara 3.151 cambios (+2.713/-438) y contiene, entre otros, `index.html`, `clubes.html`, `css/cinematic.css`, `css/banquillo-premium-v4.css`, `css/banquillo-accesibilidad-v42.css`, `css/sidebar-fija.css`, `js/cinematic.js`, `js/install-app.js`, `js/auth.js`, `js/views1.js`, `js/views3.js`, `manifest.webmanifest`, iconos, imágenes y `tools/sync-produccion.ps1`. También se incorpora un APK identificado como versión de prueba; su presencia en el repositorio no acredita que esté validado para distribución.
- El README documenta cómo ejecutar la web estática con `python -m http.server 8000 --bind 127.0.0.1`, indica que se debe abrir `http://localhost:8000` y describe la portada cinematográfica carbón/verde lima. También documenta el sincronizador para comparar los archivos servidos en la URL oficial con la copia local.
- Inspección parcial de código: la portada usa una capa cinematográfica con escena de estadio/túnel, CTA de acceso/registro y demostración táctica; se añaden panel de descarga/instalación, manifiesto PWA, estilos de accesibilidad y barra lateral fija en escritorio (a partir de 900 px). La vista móvil mantiene su navegación propia según el comentario del CSS. Las vistas de entrenador siguen en módulos JavaScript existentes. No se realizó una auditoría línea a línea de los 41 archivos enumerados por el diff ni una prueba visual de navegador.
- El commit se presenta como sincronización de archivos que ya servía producción, no como despliegue nuevo. No se ha podido confirmar desde Vercel que el dominio público esté sirviendo exactamente este SHA.
- Se revisó `tools/sync-produccion.ps1`: descarga HTML/CSS/JS y recursos referenciados del host configurado, excluye APK/ZIP/EXE/DMG/MSI/PDF y deja la revisión del resultado a `git diff`. No se ejecutó el script.
- No se hicieron cambios de código en esta revisión.

### 16.2 Supabase — comprobaciones actuales de solo lectura
- Proyecto `dsewztxveqgwhyuyyyoq`: estado `ACTIVE_HEALTHY`; PostgreSQL 17.11.
- Inventario: 19 tablas públicas, las 19 con RLS habilitado; 25 políticas; 30 migraciones registradas. La última sigue siendo `20261122114719_privilegios_cliente_candidata`. No hay migraciones nuevas asociadas al commit de hoy.
- Consulta de catálogo: 43 funciones `SECURITY DEFINER` ejecutables por `authenticated`; 0 detectadas como ejecutables por `anon`; 6 tablas con RLS activo sin políticas. El Advisor también señala protección de contraseñas filtradas desactivada (WARNING), una tabla sin clave primaria, 8 claves foráneas sin índice de cobertura y un índice no usado (avisos INFO de rendimiento).
- Se releyó la definición de `public.banquillo_create_club`: sigue llamando a `banquillo_charge_management('club', v_id::text, 10)`. El requisito de Fase 1 sin cobros continúa incumplido en esa ruta. No se ejecutó la función ni se alteraron saldos.
- Columnas actuales de `banquillo_director_events`: `id, club_id, team_id, message_id, kind, title, created_at`. No aparecen campos explícitos de actor/campo/valor anterior/valor nuevo; la auditoría funcional sigue incompleta.
- Solo se consultó catálogo/esquema y definiciones SQL. No se consultaron nombres, correos, plantillas, convocatorias ni datos personales de menores.

### 16.3 Analista Banquillo
- Repositorio: el último SHA de `main` es el commit de sincronización citado arriba.
- Vercel: la búsqueda de proyectos vinculados a este repositorio en la conexión disponible no devolvió ningún proyecto; el contexto de Git disponible solo mostró otro proyecto no relacionado. Por tanto, no se pudo consultar el historial de despliegues, errores de runtime ni métricas de este proyecto.
- URL oficial `https://banquilloentrenador.vercel.app/`: intento de apertura no accesible desde la herramienta. Estado **no verificado**; no se declara caída ni funcionamiento.
- Tráfico, usuarios activos, uptime y rendimiento: no disponibles. No se estiman ni se inventan.
- No se utiliza ni se considera oficial el dominio histórico `banquillo.vercel.app`.

### 16.4 Comparación, incidencias y próximos pasos
- Cambio confirmado frente a la revisión anterior: `main` avanzó desde el commit documental `4bf57a5...` al commit `0a8231a...`, incorporando la sincronización de interfaz, recursos, documentación local y herramienta de sincronización. No hay cambios confirmados de esquema Supabase.
- Fase 1: sigue pendiente retirar el cargo heredado de creación de club (sin aplicarlo todavía), completar auditoría con actor/campo/anterior/nuevo, probar notificaciones agrupadas, verificar el límite de 12 equipos con concurrencia y confirmar la vinculación del equipo Prebenjamín sin exponer datos personales.
- Seguridad: revisar individualmente las 43 funciones privilegiadas y las seis tablas RLS sin políticas; evaluar el aviso de protección de contraseñas filtradas. Los avisos del Advisor no demuestran por sí solos una vulnerabilidad explotable.
- Interfaz: realizar pruebas manuales en escritorio y móvil sobre portada, acceso/registro, selector de club/equipo, dirección deportiva, barra lateral, panel de instalación y estados de accesibilidad. Comprobar contraste real y navegación por teclado; la lectura de CSS no sustituye pruebas.
- Bloqueo de observabilidad: falta que la conexión de Vercel permita localizar el proyecto correcto o disponer de evidencias de despliegue/analítica. Hasta entonces, disponibilidad y métricas quedan como no verificadas/no disponibles.
- Trabajo realizado hoy: lectura del documento, consulta de commits y diff, lectura selectiva de README/HTML/CSS/JS/sincronizador, inventario de Supabase, migraciones, Advisors y consultas SQL de catálogo. No se modificaron código, datos, migraciones, permisos, políticas ni configuración de producción.
- Se mantienen fuera de Fase 1 los cobros/suscripciones, avisos de IA, identidad e historial transversal de jugadores y deshacer cambios. Los tres últimos continúan en la hoja de ruta posterior.


## 17. Revisión diaria — 12 de diciembre de 2026

### 17.1 GitHub y cambios desde la revisión anterior
- Se consultó este documento antes de iniciar la auditoría.
- HEAD documental observado en `main`: `9494ac2d910f210cfe1135ddf4330b0f52db0433`. El commit de código más reciente sigue siendo `0a8231a1707e83552e15764b40fe21a98bc14980`; no se identificaron commits de código posteriores. La actividad más reciente es documental.
- No se modificó código ni se ejecutaron pruebas de frontend en esta revisión.

### 17.2 Supabase — inventario de solo lectura
- Proyecto `dsewztxveqgwhyuyyyoq`: `ACTIVE_HEALTHY`, PostgreSQL 17.11, región `eu-central-1`.
- Se observan 19 tablas públicas y RLS habilitado en las 19. Inventario: `profiles`, `seasons_meta`, `season_members`, `docs`, `join_attempts`, `banquillo_clubs`, `banquillo_club_directors`, `banquillo_teams`, `banquillo_club_codes`, `banquillo_team_staff`, `banquillo_club_seasons`, `banquillo_team_codes`, `banquillo_club_settings`, `banquillo_management_wallet`, `banquillo_management_charges`, `banquillo_team_messages`, `banquillo_director_events`, `banquillo_team_members` y `banquillo_match_schedules`.
- Recuentos agregados devueltos por el inventario: 1 club, 1 equipo, 1 temporada de club, 1 miembro de staff, 0 directores adicionales, 0 miembros en `banquillo_team_members`, 55 documentos en `docs`, 4 perfiles, 2 temporadas y 11 intentos de unión. No se consultaron nombres, correos ni contenido de documentos de menores.
- Hay 30 migraciones registradas. La última es `20261122114719_privilegios_cliente_candidata`; no aparece una migración nueva en esta revisión.
- El inventario confirma que la base de Fase 1 existe parcialmente y ya no debe describirse como inexistente.

### 17.3 Verificación de requisitos de Fase 1
- **Clubes/equipos:** las tablas y relaciones principales existen.
- **Límite de 12 equipos:** la función `banquillo_create_club_team` comprueba el total de equipos no archivados y usa un bloqueo asesor transaccional por club antes de crear. El límite de 12 está implementado en esa ruta; falta probarlo con datos ficticios y concurrencia.
- **Director deportivo:** existe `banquillo_club_directors`; la función de creación de equipo verifica titularidad o pertenencia a dirección deportiva.
- **Cobros fuera de alcance:** la definición actual de `banquillo_create_club` sigue ejecutando `banquillo_charge_management('club', ..., 10)`. Esto contradice la decisión de no implementar cobros en Fase 1 y constituye un bloqueo funcional antes de considerar completa la creación de clubes. No se ejecutó la función ni se alteraron saldos. Preparar una propuesta de corrección y rollback, pero no aplicarla sin autorización.
- **Registro de cambios:** `banquillo_director_events` contiene eventos acotados (por ejemplo, resolución de actas/convocatorias), pero no tiene columnas explícitas de actor, entidad/campo y valor anterior/nuevo. El historial de auditoría acordado sigue incompleto.
- **Notificaciones:** existen `banquillo_team_messages` y `banquillo_director_events`; el esquema consultado no muestra un identificador de agrupación. La existencia de mensajes/eventos no demuestra que la agrupación y el flujo de lectura estén terminados en la interfaz.
- **Vinculación del Prebenjamín existente:** hay un club y un equipo en el esquema, pero esta consulta agregada no demuestra que sean el club/equipo correctos ni que el contenido histórico esté vinculado íntegramente. Requiere comprobación controlada de relaciones y continuidad, sin exponer datos personales ni modificar registros.

### 17.4 Seguridad y rendimiento — asesores actuales
- 43 funciones `SECURITY DEFINER` accesibles por `authenticated` generan avisos WARNING. El resultado actual no incluye avisos equivalentes para ejecución por `anon`; esto no sustituye la revisión individual de autorización dentro de cada función.
- Protección de contraseñas filtradas desactivada: WARNING.
- Seis tablas con RLS habilitado y sin políticas: `banquillo_club_codes`, `banquillo_management_charges`, `banquillo_management_wallet`, `banquillo_team_codes`, `join_attempts` y `seasons_meta`. Es un aviso de configuración que debe interpretarse junto con los privilegios efectivos y las RPC; no demuestra por sí solo exposición pública.
- Ocho claves foráneas sin índice de cobertura, una tabla sin clave primaria (`join_attempts`) y un índice no usado. Son avisos de rendimiento/mantenimiento, no incidentes de disponibilidad demostrados.
- Los chequeos de seguridad, rendimiento y salud devolvieron estado completo; no se recibió un hallazgo crítico en el resultado consultado.

### 17.5 Analista Banquillo
- Repositorio: sin cambios de código posteriores a `0a8231a`; último commit posterior observado de documentación: `9494ac2`.
- Web oficial `https://banquilloentrenador.vercel.app/`: intento de apertura no accesible desde la herramienta. Estado **no verificado**; no se declara caída ni funcionamiento.
- Supabase: estado de proyecto `ACTIVE_HEALTHY` medido en la consulta.
- Despliegues, errores de runtime, tráfico, usuarios activos, uptime y métricas de rendimiento: no disponibles en las conexiones consultadas.
- Comparación con el 11-12-2026: no hay nuevo commit de código ni migración; sí hay cambios en los recuentos agregados de tablas/documentos. No se puede atribuir esa variación a actividad de usuarios sin analítica autorizada.
- Incidencias abiertas prioritarias: cargo de 10 Silbatos al crear club; auditoría anterior/nuevo incompleta; agrupación de notificaciones no acreditada; enlace histórico del Prebenjamín pendiente de validar; avisos de seguridad/rendimiento indicados arriba.

### 17.6 Trabajo realizado y siguientes pasos
- Trabajo realizado: lectura previa de la hoja de ruta, consulta de commits, inventario de tablas y migraciones, asesores Supabase y lectura de definiciones/constraints de creación de clubes y equipos. Solo lecturas; no se alteraron código, datos, migraciones, permisos, políticas ni configuración de producción.
- Siguientes pasos recomendados:
  1. Diseñar y revisar una corrección para eliminar el cargo de Silbatos de la creación de club, manteniendo fuera de alcance cualquier cobro/suscripción.
  2. Diseñar la auditoría genérica con actor, fecha, entidad, campo, valor anterior y valor nuevo.
  3. Definir agrupación de notificaciones y estados de lectura en esquema e interfaz.
  4. Preparar pruebas ficticias del límite de 12 equipos y de roles/aislamiento entre clubes.
  5. Verificar la vinculación del equipo Prebenjamín mediante relaciones y recuentos no identificativos, preservando todos los documentos históricos.
  6. Revisar individualmente las 43 funciones privilegiadas y resolver los avisos con mínimo privilegio, copia de seguridad y plan de rollback.
- Se mantienen fuera de Fase 1 los cobros/suscripciones. Siguen en fases posteriores los avisos de IA, la identidad/historial transversal de jugadores y deshacer cambios.


## 18. Informe semanal — 13 de diciembre de 2026

### 18.1 Resumen ejecutivo (periodo 7–13 de diciembre)
- La principal evolución confirmada del periodo fue la sincronización de la interfaz existente con `main` mediante el commit `0a8231a1707e83552e15764b40fe21a98bc14980` (11-12-2026). El commit documenta que incorporó 61 archivos servidos por la versión publicada y que no cambió Supabase ni producción. No se debe interpretar la sincronización Git como un despliegue nuevo.
- Después se incorporaron revisiones documentales: `9494ac2d910f210cfe1135ddf4330b0f52db0433` (11-12) y `41c3b26bc09a91cdbb6db0131db45552df1ee2d4` (12-12).
- En la consulta de commits más reciente del 13-12 no aparecen commits posteriores a `41c3b26`. Por tanto, hoy no se acredita nuevo cambio de código, migración ni despliegue.
- Supabase se encuentra `ACTIVE_HEALTHY`, PostgreSQL 17.11, región `eu-central-1`. El inventario confirma 19 tablas públicas con RLS habilitado y 30 migraciones; la última sigue siendo `20261122114719_privilegios_cliente_candidata`.

### 18.2 Cambios confirmados y comparación semanal
- Código: el commit `0a8231a` sincronizó recursos HTML/CSS/JS, portada, selector de clubes, estilos de accesibilidad, navegación lateral y PWA. No se dispone de una prueba de navegador que certifique todas las pantallas ni de confirmación de que el SHA esté desplegado actualmente.
- Documentación: los commits `9494ac2` y `41c3b26` añadieron revisiones del 11 y 12 de diciembre. La lectura actual de este archivo confirma que ambas secciones permanecen en `main`.
- Base de datos: no hay migraciones nuevas en el periodo cubierto por las evidencias disponibles. No se ejecutaron migraciones ni escrituras SQL.
- Comparación con el periodo anterior: se pasó de una hoja de ruta que describía la sincronización pendiente a una rama `main` que ya contiene los archivos de interfaz que el commit declara sincronizados. La Fase 1 de backend ya contaba con tablas y RPC antes de esta semana; no hay evidencia de que sus pendientes funcionales se hayan resuelto durante estos siete días.

### 18.3 Seguridad y riesgos pendientes
- El asesor Supabase consultado el 13-12 mantiene WARNING por protección de contraseñas filtradas desactivada y 43 funciones `SECURITY DEFINER` ejecutables por `authenticated`. La advertencia exige revisión función por función; no demuestra por sí sola una explotación ni justifica revocar permisos masivamente.
- Persisten seis tablas con RLS activo sin políticas: `banquillo_club_codes`, `banquillo_management_charges`, `banquillo_management_wallet`, `banquillo_team_codes`, `join_attempts` y `seasons_meta`. Debe verificarse el acceso efectivo combinado con privilegios/RPC antes de clasificarlo como exposición.
- Avisos INFO previos: ocho claves foráneas sin índice de cobertura, una tabla sin clave primaria (`join_attempts`) y un índice no usado. No se han aplicado correcciones.
- Sigue pendiente evaluar y activar la protección de contraseñas filtradas tras revisar impacto y configuración de Auth.

### 18.4 Estado funcional de Fase 1 e incidencias
- Clubes/equipos/directores: existen tablas y funciones base. El límite de 12 equipos está implementado en la ruta de creación revisada, con bloqueo asesor transaccional por club; falta prueba controlada de concurrencia y permisos.
- Cobros: la definición revisada de `banquillo_create_club` aún llama a `banquillo_charge_management('club', ..., 10)`. Es incompatible con el alcance aprobado sin cobros/suscripciones. No se ejecutó ni se modificó.
- Auditoría: `banquillo_director_events` no contiene todavía campos genéricos explícitos para actor, campo, valor anterior y valor nuevo.
- Notificaciones agrupadas: existen tablas de mensajes/eventos, pero no se ha demostrado el agrupamiento completo ni su comportamiento de lectura en UI.
- Prebenjamín existente: el inventario agregado no acredita la identidad del equipo ni la continuidad de sus relaciones/documentos; requiere validación no identificativa y de solo lectura antes de cualquier vinculación.

### 18.5 Analista Banquillo
- Repositorio: último commit observado `41c3b26` (documentación, 12-12); último cambio de código observado `0a8231a` (11-12). Sin commits nuevos el 13-12.
- Supabase: `ACTIVE_HEALTHY` medido en la consulta del 13-12.
- URL oficial `https://banquilloentrenador.vercel.app/`: apertura no accesible desde la herramienta. Estado **no verificado**; no se declara caída ni funcionamiento.
- Vercel/despliegues actuales, errores de runtime, uptime, tráfico, usuarios activos y rendimiento: no disponibles en las conexiones consultadas. No se estiman cifras.
- Comparación frente a la semana previa: hay evidencia de sincronización de interfaz en GitHub y dos actualizaciones documentales; no hay evidencia de nuevas migraciones ni de cambios en producción. No hay analítica autorizada disponible para comparar actividad agregada.

### 18.6 Prioridades de la próxima semana
1. Preparar propuesta revisable para retirar el cargo de 10 Silbatos de la creación de clubes, con pruebas aisladas y plan de rollback; no aplicarla a producción sin autorización.
2. Diseñar auditoría genérica con actor, fecha, entidad, campo, valor anterior y nuevo.
3. Especificar y probar agrupación de notificaciones y estados de lectura.
4. Preparar pruebas con datos ficticios para límite de 12 equipos, concurrencia, roles y aislamiento entre clubes.
5. Validar por relaciones y recuentos no identificativos la continuidad del Prebenjamín existente, sin modificar datos.
6. Revisar individualmente las 43 funciones privilegiadas y las seis tablas sin políticas, sin revocaciones masivas.
7. Conseguir evidencia de despliegue y pruebas reales de navegador para escritorio y móvil; mantener disponibilidad como no verificada hasta entonces.
8. Evaluar restauración de copia de seguridad antes de cualquier cambio de esquema o permisos.

### 18.7 Alcance, pruebas y límites de esta revisión
- Fuentes consultadas: hoja de ruta en `main`, búsqueda de commits, estado del proyecto Supabase, inventario detallado de tablas, registro de migraciones y asesor de incidencias de seguridad/rendimiento/salud.
- Pruebas realizadas: consultas de solo lectura a GitHub y Supabase. No se realizaron pruebas funcionales de interfaz, pruebas de concurrencia, restauración de backup ni pruebas con usuarios.
- No se modificaron código, datos reales, migraciones, permisos, políticas ni configuración de producción durante este informe.
- No se consultaron nombres, correos ni contenido de documentos de menores.
- Quedan fuera de Fase 1 cobros/suscripciones. Se conservan para fases posteriores los avisos de IA, la identidad/historial transversal de jugadores y deshacer cambios.


## 19. Revisión diaria — 14 de diciembre de 2026

### 19.1 GitHub y cambios
- Rama revisada: `main`.
- Último commit observado: `1c27183180016f4b150464ab2564ae6954721817` (`docs: informe semanal Banquillo 2026-12-13`, 13-12-2026).
- Último cambio de código observado: `0a8231a1707e83552e15764b40fe21a98bc14980` (11-12-2026). No aparecen commits posteriores de código en la consulta de commits.
- No se detectaron cambios nuevos de código en esta revisión. La actividad reciente posterior al cambio de interfaz ha sido documental.
- El documento maestro se leyó antes de trabajar. Se corrigió su URL oficial para reflejar la dirección confirmada por el usuario.

### 19.2 Supabase — estado e inventario de solo lectura
- Proyecto `dsewztxveqgwhyuyyyoq`: `ACTIVE_HEALTHY`; PostgreSQL 17.11.0.018; región `eu-central-1`.
- Inventario: 19 tablas públicas, todas con RLS habilitado. Tablas de Fase 1 presentes: clubes, directores, equipos, códigos de club/equipo, staff, temporadas de club, configuración, wallet/cargos de gestión, mensajes, eventos de dirección, miembros de equipo y reservas de partidos.
- Migraciones registradas: 30. Última: `20261122114719_privilegios_cliente_candidata`. No se detectaron migraciones nuevas.
- Recuentos agregados consultados: 1 club, 1 equipo, 1 temporada de club, 1 miembro de staff, 0 directores adicionales, 0 miembros en `banquillo_team_members`, 55 documentos, 4 perfiles, 2 temporadas y 11 intentos de unión. Son recuentos, no validan por sí solos la identidad ni continuidad del Prebenjamín. No se consultaron nombres, correos ni contenido de documentos de menores.
- No se ejecutaron escrituras SQL ni pruebas que alteren datos.

### 19.3 Asesores de seguridad, rendimiento y salud
- Seguridad: 6 tablas con RLS sin políticas (`banquillo_club_codes`, `banquillo_management_charges`, `banquillo_management_wallet`, `banquillo_team_codes`, `join_attempts`, `seasons_meta`); 43 funciones `SECURITY DEFINER` ejecutables por `authenticated`; protección de contraseñas filtradas desactivada.
- Rendimiento: 8 claves foráneas sin índice de cobertura; `join_attempts` sin clave primaria; índice `seasons_meta_owner_id_idx` sin uso observado.
- Salud: el asesor no devolvió hallazgos.
- Los avisos requieren revisión individual. No prueban por sí solos explotación ni justifican revocaciones masivas.

### 19.4 Verificación de bloqueo de cobros
- Se leyó la definición SQL de `public.banquillo_create_club(text,text)` en modo de solo lectura.
- La función sigue llamando a `public.banquillo_charge_management('club', v_id::text, 10)`. Se confirma que el cargo de 10 Silbatos continúa presente y contradice el alcance sin cobros de Fase 1.
- No se ejecutó la función, no se modificaron saldos y no se aplicó corrección.

### 19.5 Analista Banquillo
- URL oficial: `https://banquilloentrenador.vercel.app/`. La apertura desde la herramienta no fue accesible; disponibilidad **no verificada**. No se declara caída.
- Supabase: `ACTIVE_HEALTHY` medido en esta revisión.
- Despliegues, errores de runtime, uptime, tráfico, usuarios activos y rendimiento: no disponibles.
- Comparación con el 13-12: mismo HEAD de GitHub, mismas 30 migraciones y 19 tablas en el inventario; no hay cambio de código ni de esquema acreditado. Los recuentos agregados consultados coinciden con la fotografía del informe semanal. No hay fuente de analítica autorizada para inferir actividad.
- Incidencias abiertas: cargo de Silbatos al crear club; auditoría genérica anterior/nuevo no implementada; agrupación completa de notificaciones no acreditada; vinculación histórica del Prebenjamín pendiente de validar; avisos de seguridad y rendimiento pendientes.

### 19.6 Resultado y siguientes pasos
- Trabajo realizado: lectura de hoja de ruta, consulta de commits, inventario de tablas, migraciones y asesores; lectura de la definición de creación de clubes. Solo consultas de lectura.
- No hubo cambios de código ni de base de datos. No se ejecutaron migraciones ni se modificaron permisos, políticas, configuración de Auth o datos reales.
- Prioridades: (1) preparar propuesta y rollback para retirar el cargo de Silbatos; (2) diseñar auditoría con actor/campo/valor anterior/nuevo; (3) especificar agrupación de notificaciones; (4) probar límite de 12 y aislamiento con datos ficticios; (5) validar continuidad del Prebenjamín sin modificar datos; (6) revisar individualmente las 43 funciones y las seis tablas sin políticas.
- Se mantienen fuera de Fase 1 cobros/suscripciones. Siguen en fases posteriores los avisos de IA, la identidad/historial transversal de jugadores y deshacer cambios.


## 20. Revisión diaria — 15 de diciembre de 2026

### 20.1 GitHub y cambios recientes
- Rama revisada: `main`. La lectura previa de este documento se realizó antes de las demás comprobaciones.
- HEAD observado: `beb63b6df1bfaf5f957ab5e70434cb3a761ab480` (documentación, 14-12-2026).
- Últimos commits observados: `beb63b6` (14-12, documentación), `1c27183` (13-12, informe semanal), `41c3b26` (12-12, documentación), `9494ac2` (11-12, documentación) y `0a8231a` (11-12, sincronización de interfaz).
- Último cambio de código observado: `0a8231a1707e83552e15764b40fe21a98bc14980`. No hay commits posteriores de código en los seis commits más recientes consultados. No se modificó código hoy.
- Se detectó una contradicción histórica dentro de este documento: sus apartados iniciales y varias revisiones de noviembre describen el estado anterior a las migraciones de Fase 1. Esos textos son fotografías históricas, no el inventario actual. Los apartados 17–20 contienen el estado posterior y deben prevalecer para decisiones actuales.

### 20.2 Supabase — inventario actualizado de solo lectura
- Proyecto `dsewztxveqgwhyuyyyoq`: `ACTIVE_HEALTHY`; PostgreSQL 17.11.0.018; región `eu-central-1`.
- Inventario actual: 19 tablas en `public`, todas con RLS habilitado. Se mantienen las 19 tablas identificadas en el apartado 17.2.
- Recuentos agregados actuales devueltos por el inventario: `profiles` 5, `seasons_meta` 2, `season_members` 2, `docs` 55, `join_attempts` 11, `banquillo_clubs` 1, `banquillo_club_directors` 0, `banquillo_teams` 1, `banquillo_club_codes` 0, `banquillo_team_staff` 1, `banquillo_club_seasons` 1, `banquillo_team_codes` 0, `banquillo_club_settings` 0, `banquillo_management_wallet` 1, `banquillo_management_charges` 1, `banquillo_team_messages` 0, `banquillo_director_events` 0, `banquillo_team_members` 0 y `banquillo_match_schedules` 0.
- Estos recuentos se registran únicamente como datos agregados; no se consultaron nombres, correos ni contenido de documentos de menores. Los recuentos no demuestran por sí solos que el equipo existente esté vinculado correctamente.
- Migraciones: 30 registradas. La última sigue siendo `20261122114719_privilegios_cliente_candidata`. No se detectaron migraciones nuevas.
- No se ejecutaron consultas de escritura, funciones RPC, migraciones ni pruebas que alteren datos.

### 20.3 Asesores de seguridad, rendimiento y salud
- Chequeos de seguridad, rendimiento y salud: los tres grupos devolvieron estado `complete`.
- Seguridad: WARNING por 43 funciones `SECURITY DEFINER` ejecutables por `authenticated`; WARNING por protección de contraseñas filtradas desactivada. INFO por seis tablas con RLS sin políticas: `banquillo_club_codes`, `banquillo_management_charges`, `banquillo_management_wallet`, `banquillo_team_codes`, `join_attempts` y `seasons_meta`.
- Rendimiento/mantenimiento: INFO por ocho claves foráneas sin índice de cobertura; `join_attempts` sin clave primaria; e índice `seasons_meta_owner_id_idx` sin uso observado.
- No se recibió hallazgo crítico en el resultado consultado. Los avisos requieren revisar privilegios efectivos y cuerpos de funciones; no prueban por sí solos exposición explotable ni justifican revocaciones masivas.
- No se modificaron RLS, ACL, funciones, Auth ni configuración de producción.

### 20.4 Vercel y disponibilidad pública — distinción de proyectos
- La búsqueda de proyectos Vercel filtrada por el repositorio GitHub no encontró un proyecto enlazado con coincidencia directa.
- El contexto de Vercel sí muestra un proyecto llamado `banquillo-admin-privado` enlazado al repositorio `carlosbieravazquez-prog/Banquillo`. Se observaron tres despliegues de producción en estado `READY`, creados el 2-12-2026. El dominio asociado que devolvió Vercel es `banquillo-admin-privado.vercel.app`.
- Ese proyecto/dominio no coincide con la URL oficial confirmada por el usuario y no se debe presentar como prueba de despliegue de la web pública oficial.
- Se intentó abrir `https://banquilloentrenador.vercel.app/` mediante la herramienta web; la herramienta devolvió que la URL no es accesible en esta sesión. Estado de disponibilidad: **no verificado**. No se declara caída ni funcionamiento.
- No se obtuvieron métricas verificables de tráfico, usuarios activos, uptime, errores de runtime ni rendimiento.

### 20.5 Estado de Fase 1 e incidencias
- Clubes/equipos/directores: las tablas y funciones base existen.
- Límite de 12 equipos: la comprobación de implementación descrita en el apartado 17.3 sigue pendiente de prueba ficticia de concurrencia y permisos; hoy no se ejecutó esa prueba.
- Cobros: sigue pendiente corregir la llamada de cargo de 10 Silbatos dentro de `banquillo_create_club`. No se ejecutó ni se alteró saldo alguno.
- Auditoría: falta el registro genérico con actor, fecha, entidad/campo y valor anterior/nuevo.
- Notificaciones agrupadas: las tablas de mensajes/eventos existen, pero no se ha acreditado la agrupación completa ni su comportamiento de lectura en interfaz.
- Prebenjamín existente: la vinculación y continuidad histórica siguen sin verificarse mediante una comprobación controlada no identificativa.
- Comparación con el 14-12: mismo último commit de código, mismas 19 tablas y 30 migraciones; no hay cambio de código ni de esquema acreditado. Los recuentos de algunas tablas difieren de la fotografía anterior; no se atribuye esa variación a actividad concreta sin una fuente de analítica o trazabilidad autorizada.

### 20.6 Trabajo realizado, pruebas y siguientes pasos
- Fuentes consultadas: hoja de ruta en `main` (antes de trabajar), seis commits recientes, estado Supabase, inventario de tablas, migraciones, asesores Supabase, contexto de Git/Vercel, despliegues y dominios del proyecto Vercel relacionado, y comprobación de acceso a la URL oficial.
- Pruebas realizadas: consultas de solo lectura. No se realizaron pruebas de navegador funcionales, concurrencia, roles, restauración de backup ni analítica.
- No hubo cambios de código ni de base de datos. No se ejecutaron migraciones ni se alteraron datos reales, permisos, políticas o configuración de producción.
- Prioridades: (1) preparar propuesta y rollback para eliminar el cargo de Silbatos; (2) diseñar auditoría con valor anterior/nuevo; (3) especificar notificaciones agrupadas; (4) preparar pruebas ficticias del límite de 12 y aislamiento; (5) validar continuidad del Prebenjamín con recuentos y relaciones no identificativas; (6) revisar individualmente las 43 funciones y las seis tablas sin políticas; (7) aclarar la relación entre el proyecto Vercel privado y el dominio oficial sin asumir que son el mismo despliegue.
- Permanecen fuera de Fase 1 los cobros/suscripciones. Siguen en fases posteriores los avisos de IA, la identidad/historial transversal de jugadores y deshacer cambios.



## 21. Revisión diaria — 16 de diciembre de 2026

### 21.1 GitHub y cambios recientes
- Documento consultado primero desde `main`; HEAD actual al iniciar la revisión: `b0b796aca4f9cd6e56d92e13476daceccb0bc050` (15-12-2026).
- Los ocho commits más recientes consultados terminan en `b0b796a`, seguido de `beb63b6`, `1c27183`, `41c3b26`, `9494ac2` y `0a8231a`. Los cambios recientes observados son documentales; el último cambio de código identificable sigue siendo `0a8231a` (11-12-2026).
- No se detectaron commits de código nuevos desde la revisión anterior.

### 21.2 Supabase — comprobaciones actuales de solo lectura
- Proyecto `dsewztxveqgwhyuyyyoq`: `ACTIVE_HEALTHY`; PostgreSQL 17.11.0.018; región `eu-central-1`.
- Consulta directa a catálogos: 19 tablas en `public`, las 19 con RLS habilitado.
- Consulta directa de `pg_policies`: 13 tablas tienen políticas (25 políticas en total); seis tablas no tienen ninguna: `banquillo_club_codes`, `banquillo_management_charges`, `banquillo_management_wallet`, `banquillo_team_codes`, `join_attempts` y `seasons_meta`. RLS habilitado sin política implica denegación por defecto a través de RLS para roles ordinarios, pero debe comprobarse si hay acceso mediante funciones privilegiadas u otros roles; no se debe interpretar como exposición pública.
- Migraciones: 30 registradas; última `20261122114719_privilegios_cliente_candidata`. Sin migraciones nuevas.
- Inventario detallado confirma que `join_attempts` no tiene clave primaria.
- Asesores: chequeos security/performance/health completados. Seguridad: 43 funciones `SECURITY DEFINER` ejecutables por `authenticated` (WARNING) y protección de contraseñas filtradas desactivada (WARNING). Rendimiento: ocho claves foráneas sin índice de cobertura, una tabla sin PK y un índice sin uso observado. No se reportó severidad critical en los resultados consultados.
- No se ejecutaron escrituras SQL, RPC ni migraciones.

### 21.3 Confirmación del bloqueo de cobros
- Lectura de solo lectura de `pg_get_functiondef` confirma que `public.banquillo_create_club(p_name text, p_season text)` sigue siendo `SECURITY DEFINER` y llama a `public.banquillo_charge_management('club', v_id::text, 10)`.
- El cargo de 10 Silbatos continúa presente y contradice el alcance sin cobros de Fase 1. No se invocó la función ni se alteraron saldos.
- La función también aplica comprobaciones de autenticación, nombre/temporada y bloqueo transaccional por usuario; estas observaciones no sustituyen una auditoría completa de su lógica ni una prueba del límite de 12 equipos.

### 21.4 Analista Banquillo
- URL oficial confirmada: `https://banquilloentrenador.vercel.app/`. La apertura web de hoy no fue accesible en esta sesión; disponibilidad **no verificada**, sin declarar caída.
- Estado Supabase: `ACTIVE_HEALTHY` medido hoy.
- Despliegues oficiales, errores de runtime, uptime, tráfico, usuarios activos y rendimiento: no disponibles en esta revisión.
- No hay cambios nuevos de código ni migraciones que comparar con el 15-12. No se dispone de analítica autorizada para comparar actividad agregada.
- El dominio antiguo `banquillo.vercel.app` no se considera oficial.

### 21.5 Fase 1 — incidencias y prioridades
- Estructura de clubes/equipos/directores presente en las tablas y funciones existentes.
- Límite de 12 equipos: continúa pendiente una prueba aislada de concurrencia y autorización; no se afirma validación funcional completa.
- Cargo de 10 Silbatos: confirmado en la definición SQL, pendiente de propuesta de corrección y plan de rollback.
- Auditoría genérica con actor/campo/valor anterior/nuevo: pendiente.
- Notificaciones agrupadas: infraestructura parcial; agrupación completa no acreditada.
- Vinculación del Prebenjamín existente: pendiente de validar con relaciones y recuentos no identificativos.
- Seguridad: revisar individualmente las 43 funciones privilegiadas y las seis tablas sin políticas. No realizar revocaciones o cambios RLS masivos.
- Prioridades siguientes: (1) preparar corrección documental/técnica del cargo y rollback sin desplegar; (2) especificar registro de cambios; (3) especificar agrupación de notificaciones; (4) preparar pruebas ficticias del límite de 12 y aislamiento; (5) validar la vinculación existente sin leer datos personales; (6) revisar funciones y privilegios una por una.

### 21.6 Trabajo, pruebas y límites
- Fuentes consultadas: hoja de ruta de `main` antes de trabajar, ocho commits recientes, estado Supabase, inventario detallado de tablas, migraciones, asesores, catálogos PostgreSQL de tablas/RLS/políticas y definición SQL de `banquillo_create_club`.
- Pruebas realizadas: consultas de solo lectura. No se realizaron pruebas de interfaz, concurrencia, roles, restauración de backup ni analítica.
- No hubo cambios de código ni de base de datos. No se modificaron datos reales, migraciones, permisos, políticas, Auth ni configuración de producción.
- Los cobros/suscripciones permanecen fuera de Fase 1. Los avisos de IA, identidad/historial transversal de jugadores y deshacer cambios permanecen en fases posteriores.

## 22. Revisión diaria — 17 de diciembre de 2026

### 22.1 GitHub y cambios recientes
- Documento consultado antes de iniciar la revisión: docs/ESTADO_Y_HOJA_DE_RUTA.md en main. HEAD observado al inicio: f38cd332320b68ed04db18b7d08c70b270335530 (revisión documental del 16-12-2026).
- Los commits recientes consultados sitúan ese commit como HEAD de main; no se identificaron commits de código nuevos desde la última revisión. Los cambios recientes visibles corresponden a documentación.
- No se modificó código ni se ejecutaron pruebas funcionales de frontend.

### 22.2 Supabase — estado actual de solo lectura
- Proyecto dsewztxveqgwhyuyyyoq: ACTIVE_HEALTHY; PostgreSQL 17.11.0.018; región eu-central-1.
- Inventario de public: 19 tablas; 19/19 con RLS habilitado.
- pg_policies: 25 políticas distribuidas en 13 tablas. Seis tablas siguen sin políticas: banquillo_club_codes, banquillo_management_charges, banquillo_management_wallet, banquillo_team_codes, join_attempts y seasons_meta. RLS sin política no equivale por sí solo a exposición pública; hay que revisar privilegios directos y rutas SECURITY DEFINER.
- Migraciones: 30 registradas. La última sigue siendo 20261122114719_privilegios_cliente_candidata. No hay migraciones nuevas.
- El inventario confirma las entidades de clubes, directores, equipos, miembros de equipo, temporadas de club, mensajes y eventos de dirección. No se leyeron nombres ni datos personales de menores.
- Asesores Supabase: las comprobaciones de seguridad, rendimiento y salud constan como completadas. No se recibió hallazgo de severidad critical. Persisten warnings: 43 funciones SECURITY DEFINER ejecutables por authenticated y protección de contraseñas filtradas desactivada. Persisten avisos informativos: seis tablas RLS sin política, ocho claves foráneas sin índice de cobertura, join_attempts sin PK y un índice sin uso observado.
- Distinción de recuentos: una consulta directa de catálogo cuenta 64 funciones SECURITY DEFINER en el esquema public en total; el asesor identifica 43 que son ejecutables por authenticated. No son métricas contradictorias: cuentan conjuntos distintos. El número que debe tratarse como warning de exposición a usuarios autenticados es 43; las 64 requieren inventario/justificación por función, sin revocaciones masivas.
- No se ejecutaron escrituras SQL, RPC, migraciones ni cambios en permisos, políticas, Auth o datos.

### 22.3 Fase 1 y consistencia del documento
- La estructura base de clubes/equipos/directores existe en la base de datos. La existencia de tablas no demuestra que todos los flujos de interfaz estén completos ni que los permisos estén validados.
- El límite inicial de 12 equipos por club no se sometió a prueba de concurrencia en esta revisión.
- La auditoría de cambios con valor anterior/nuevo y la agrupación de notificaciones no se consideran terminadas por la mera existencia de tablas de eventos/mensajes.
- La vinculación del Prebenjamín existente no se verificó: no se inspeccionaron datos identificativos ni se modificaron relaciones.
- Sigue pendiente resolver el cargo heredado de Silbatos en la función de creación de clubes. No se invocó esa función ni se alteraron saldos. No se implementan cobros ni suscripciones en Fase 1.
- Se mantiene la hoja de ruta posterior: avisos de IA, identidad/historial de jugadores entre categorías y deshacer cambios.

### 22.4 Analista Banquillo
- URL oficial confirmada: https://banquilloentrenador.vercel.app/. La apertura directa no fue accesible en esta sesión; disponibilidad: no verificada, sin declarar caída.
- Despliegues oficiales, errores de runtime, uptime, tráfico, actividad agregada y métricas de rendimiento: no disponibles en esta revisión.
- No hay cambios nuevos de código ni migraciones que comparar con el 16-12. No existe fuente de analítica autorizada en esta comprobación para comparar usuarios o visitas.
- No se considera oficial banquillo.vercel.app.

### 22.5 Trabajo realizado, pruebas y siguientes pasos
- Fuentes: documento maestro de main antes de trabajar; historial reciente de commits; estado del proyecto Supabase; inventario de tablas; historial de migraciones; consulta agregada de catálogos PostgreSQL; asesores Supabase; intento de apertura de la URL oficial.
- Pruebas: consultas de solo lectura. No se probaron interfaz, navegador real, roles, aislamiento entre clubes, concurrencia, restauración de backup ni flujos de usuario.
- Resultado: sin cambios de código ni de base de datos. La única modificación de esta revisión es este registro documental.
- Prioridades: (1) diseñar propuesta y rollback para eliminar el cargo de Silbatos sin ejecutar cambios; (2) auditar una a una las funciones SECURITY DEFINER, distinguiendo las 43 ejecutables por authenticated del total de 64; (3) revisar privilegios y uso previsto de las seis tablas RLS sin políticas; (4) especificar auditoría con valor anterior/nuevo; (5) definir agrupación y lectura de notificaciones; (6) preparar pruebas ficticias del límite de 12 y aislamiento; (7) validar la relación del Prebenjamín existente con consultas no identificativas y copia verificable previa a cualquier cambio.
- No se modificaron datos reales, código, permisos, políticas, migraciones ni configuración de producción.

## 23. Revisión diaria — 18 de diciembre de 2026

### 23.1 GitHub y cambios
- Se leyó este documento desde `main` antes de iniciar las comprobaciones. HEAD inicial: `446777295954bbc188cef76d10e44910bbd585d7` (registro documental del 17-12-2026).
- El historial reciente confirma que el commit más reciente antes de esta revisión es `4467772`; el anterior es `f38cd33`. Los cambios entre ambos corresponden al registro documental diario. No se identificaron cambios de código nuevos.
- No se ejecutó CI ni pruebas funcionales en esta revisión.

### 23.2 Supabase — datos medidos en modo de solo lectura
- Proyecto `dsewztxveqgwhyuyyyoq`: `ACTIVE_HEALTHY`; PostgreSQL 17.11.0.018; región `eu-central-1`.
- Inventario `public`: 19 tablas, todas con RLS habilitado. Recuentos agregados devueltos: profiles 5; seasons_meta 2; season_members 2; docs 55; join_attempts 11; banquillo_clubs 1; banquillo_club_directors 0; banquillo_teams 1; banquillo_club_codes 0; banquillo_team_staff 1; banquillo_club_seasons 1; banquillo_team_codes 0; banquillo_club_settings 0; banquillo_management_wallet 1; banquillo_management_charges 1; banquillo_team_messages 0; banquillo_director_events 0; banquillo_team_members 0; banquillo_match_schedules 0. Solo se registran agregados; no se consultó contenido de documentos ni información identificativa.
- Migraciones registradas: 30; última `20261122114719_privilegios_cliente_candidata`. No hay migraciones nuevas respecto a la revisión anterior.
- Asesor de seguridad: 43 funciones SECURITY DEFINER ejecutables por `authenticated` (WARNING); protección de contraseñas filtradas desactivada (WARNING); seis tablas con RLS sin políticas (INFO): banquillo_club_codes, banquillo_management_charges, banquillo_management_wallet, banquillo_team_codes, join_attempts y seasons_meta.
- Asesor de rendimiento: ocho claves foráneas sin índice de cobertura (INFO), join_attempts sin clave primaria (INFO) e índice seasons_meta_owner_id_idx sin uso observado (INFO). Asesor de salud: sin hallazgos devueltos.
- La lectura de solo lectura de la definición de `banquillo_create_club(text,text)` confirma que sigue siendo SECURITY DEFINER, fija `search_path` vacío y conserva la llamada `banquillo_charge_management('club', v_id::text, 10)`. El cargo de 10 Silbatos sigue presente y contradice el alcance sin cobros de Fase 1. No se invocó la función ni se alteraron saldos.

### 23.3 Analista Banquillo
- URL oficial confirmada: https://banquilloentrenador.vercel.app/. La apertura directa no fue accesible desde la herramienta en esta revisión; disponibilidad: **no verificada**. No se declara caída.
- No se consultaron hoy métricas de despliegue, runtime, tráfico, usuarios activos, uptime ni rendimiento; se marcan como no disponibles, no como cero.
- No hay cambios nuevos de código ni migraciones frente al 17-12. No se dispone de fuente de analítica autorizada para comparar actividad agregada.
- No se considera oficial el dominio antiguo `banquillo.vercel.app`.

### 23.4 Fase 1 — estado y bloqueos
- La estructura base de clubes, directores, equipos, temporadas, staff, mensajes y eventos existe en Supabase; la existencia de tablas no acredita por sí sola la finalización de los flujos de interfaz o sus pruebas de autorización.
- Límite inicial de 12 equipos: pendiente de prueba ficticia de concurrencia y permisos.
- Registro de cambios con valor anterior/nuevo: pendiente de implementar/validar.
- Notificaciones agrupadas: no se ha acreditado el comportamiento completo de agrupación y lectura.
- Vinculación del Prebenjamín existente: pendiente de validar mediante relaciones y recuentos no identificativos.
- Bloqueo de cobros: cargo de 10 Silbatos en creación de club confirmado; pendiente propuesta de corrección, copia verificable y rollback antes de cualquier cambio.

### 23.5 Trabajo realizado y límites
- Fuentes: documento maestro de main, historial reciente de commits, estado del proyecto Supabase, inventario de tablas, migraciones, asesores de seguridad/rendimiento/salud, definición SQL de la función de creación de clubes y apertura de la URL oficial.
- Pruebas realizadas: consultas de solo lectura. No se probaron interfaz, navegador real, roles, aislamiento entre clubes, concurrencia, restauración de backup ni analítica.
- No hubo cambios de código ni de base de datos. No se ejecutaron migraciones, funciones RPC ni escrituras; no se alteraron datos reales, permisos, políticas, Auth o configuración de producción.
- Prioridades: (1) preparar corrección y rollback del cargo de Silbatos sin desplegar; (2) auditar una por una las 43 funciones SECURITY DEFINER expuestas a authenticated y validar controles de autorización; (3) revisar privilegios de las seis tablas RLS sin políticas; (4) especificar auditoría con valor anterior/nuevo; (5) definir agrupación/lectura de notificaciones; (6) preparar pruebas ficticias del límite de 12 y aislamiento; (7) validar la vinculación existente del Prebenjamín sin exponer datos personales.
- Cobros/suscripciones permanecen fuera de Fase 1. Avisos de IA, identidad/historial de jugadores entre categorías y deshacer cambios siguen en fases posteriores.
