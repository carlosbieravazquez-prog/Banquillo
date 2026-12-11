# Banquillo · El Banquillo del Entrenador

Banquillo es una aplicación web para entrenadores y clubes de fútbol base. Reúne la plantilla, los entrenamientos y los partidos de cada temporada para que el cuerpo técnico pueda preparar una convocatoria desde el ordenador y consultar la ficha del partido desde el móvil.

**[Abrir Banquillo](https://banquilloentrenador.vercel.app/)**

## Cómo se usa durante la temporada

| Momento | Qué puedes hacer |
| --- | --- |
| Al empezar la temporada | Organizar los equipos y preparar la plantilla de jugadores. |
| Durante la semana | Planificar los entrenamientos y registrar la asistencia. |
| Antes del partido | Revisar la disponibilidad de los jugadores y preparar la convocatoria. |
| Después del partido | Completar la ficha del encuentro y registrar los minutos jugados. |
| Al revisar la evolución de un jugador | Consultar sus datos de la temporada y generar su informe individual en PDF. |

## Desarrollo local

La interfaz se sirve como una web estática desde `index.html`. Con Git y Python 3 instalados, ejecuta estos comandos para abrir una copia local:

```bash
git clone https://github.com/carlosbieravazquez-prog/Banquillo.git
cd Banquillo
python -m http.server 8000 --bind 127.0.0.1
```

Abre [localhost:8000](http://localhost:8000/) en el navegador. El servidor local sirve la interfaz. Las funciones de cuenta y los datos de los equipos utilizan el proyecto de Supabase configurado en la aplicación.

Abre siempre la dirección `http://localhost:8000`, no el archivo `index.html` con doble clic: con `file://` no funcionan el enrutado por hash ni la sesión de Supabase.

### Comprobar que estás viendo la versión publicada

La portada actual es la cinemática, en negro y con acento lima, con el titular «EL FUTURO DE TU CLUB EMPIEZA AQUÍ». Si al abrir localhost ves la portada antigua, azul y con tarjetas grandes, tu copia es anterior al 22 de noviembre de 2026. Actualízala:

```bash
git fetch origin
git switch main
git pull --ff-only
```

La rama `main` refleja lo que está desplegado. Cada publicación se etiqueta con `produccion-AAAA-MM-DD`; no se editan archivos directamente en Vercel. Si detectas que producción y `main` difieren, ejecuta el sincronizador y revisa el resultado antes de commitear:

```powershell
powershell -ExecutionPolicy Bypass -File tools/sync-produccion.ps1
git status --short
git diff --stat
```

El sincronizador descarga el HTML, CSS y JavaScript que sirve producción. No incluye el APK de prueba ni toca Supabase, RLS o datos.
