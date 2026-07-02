# agente-anuncios-producto-fisico

Skill de Claude Code que convierte la foto de un producto físico (bebida, cosmético, perfume, suplemento, gadget, ropa, etc.) en un **anuncio de video completo**: propone un storyboard, genera la lámina de imagen real, la recorta en escenas y genera el video final con audio (voz en off opcional), todo con tu aprobación en cada paso clave.

## Requisitos previos
- [Claude Code](https://claude.com/claude-code) instalado.
- `curl` y `jq` (vienen preinstalados en macOS/Linux; en Windows, usar WSL).
- Python 3 con la librería `Pillow` instalada (`pip install Pillow`) — se usa para recortar la lámina de storyboard en escenas individuales.
- Una cuenta en [Wavespeed](https://wavespeed.ai) (genera las imágenes y el video).

## Instalación
1. Descarga o clona esta carpeta completa a tu computadora (ej. a tu carpeta de Descargas).
2. Abre Claude Code (o Claude Desktop) en cualquier proyecto, y escríbele exactamente esto:

   > Acabo de descargar la skill "**agente-anuncios-producto-fisico**" y está en `~/Downloads/agente-anuncios-producto-fisico`. Instálala: muévela a `~/.claude/skills/agente-anuncios-producto-fisico/` y confírmame cuando quede lista para usar.

   Claude se encarga de moverla al lugar correcto — no necesitas usar la Terminal ni copiar archivos a mano.
3. **Alternativa manual** (si prefieres hacerlo tú mismo): pega la carpeta completa en `~/.claude/skills/agente-anuncios-producto-fisico/` — el archivo `SKILL.md` debe quedar directo ahí adentro, no dentro de una subcarpeta extra — y reinicia Claude Code.

## Configura tu API key
Primero consigue tu propia key (tabla abajo). Ya con ella a la mano, puedes pedírselo a Claude en vez de crear el archivo tú mismo:

> En la skill "**agente-anuncios-producto-fisico**" (`~/.claude/skills/agente-anuncios-producto-fisico/`), crea un archivo `.env` a partir de `.env.example` y pon esta key: `WAVESPEED_API_KEY=<pega aquí tu key>`.

| Variable | Para qué sirve | Cómo conseguirla |
|---|---|---|
| `WAVESPEED_API_KEY` | Genera la lámina de storyboard (`openai/gpt-image-2/edit`) y el video final (`bytedance/seedance-2.0-fast/text-to-video-turbo`) | wavespeed.ai → crear cuenta → dashboard.wavespeed.ai → "API Keys" → crear/copiar una key (empieza con `wsk_`) |

Nota: Wavespeed cobra por generación (créditos) — cada lámina de imagen y cada video consumen crédito real de tu cuenta.

## Cómo usarla
Sube la foto de tu producto a Claude Code y dile, por ejemplo:
- "Hazme un anuncio en video para este producto."
- "Quiero un storyboard de 6 escenas para esta botella, con voz en off femenina."
- "Anímame este producto en un video de 14 segundos."

Claude te va a preguntar cuántas escenas quieres (2 a 7, cada una dura 2 segundos) y si quieres voz en off (y en ese caso, género y tono). Luego te muestra:
1. Una propuesta de storyboard en texto, para tu aprobación.
2. La lámina de imagen ya generada, para tu aprobación.
3. El prompt final del video, para tu aprobación antes de generarlo (este paso gasta el crédito más alto).

Al final entrega: la lámina de storyboard, el recorte en escenas individuales, el prompt de video usado, y el video final ya generado.
