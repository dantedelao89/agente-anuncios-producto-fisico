#!/usr/bin/env bash
# gen_final_video.sh — genera el video final del anuncio con
# bytedance/seedance-2.0-fast/text-to-video-turbo, usando las escenas recortadas
# (Paso 7 de SKILL.md) como reference_images, en el MISMO orden que [Image1]..[ImageN]
# dentro del prompt (Paso 8).
#
# Uso:
#   gen_final_video.sh <prompt_file> <duration> <resolution> <aspect_ratio> <out_dir> <escena1> [escena2 ... escenaN]
#
#   prompt_file    archivo de texto con el prompt de video completo (Paso 8: referencias
#                  etiquetadas + timestamps + PRODUCT LOCK + bloque de voz/no-voz)
#   duration       segundos totales del video (N escenas x 2s; ver "Regla de duración")
#   resolution     480p | 720p | 1080p ...
#   aspect_ratio   9:16 | 16:9 | 1:1 ... (9:16 vertical es el default de este skill)
#   out_dir        carpeta destino (se crea si no existe)
#   escenaN        rutas locales o URLs de escena_1.png ... escena_N.png (orden = [ImageN])
#
# Modelo: bytedance/seedance-2.0-fast/text-to-video-turbo (Wavespeed API vía ws_api.sh).
# generate_audio siempre va en true: Seedance genera audio nativo (voz/SFX/música) en la
# misma pasada — el bloque de voz-en-off vs no-diálogo se controla DENTRO del prompt (Paso 8),
# no con este flag.
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"

if [ "$#" -lt 6 ]; then
  echo "Uso: gen_final_video.sh <prompt_file> <duration> <resolution> <aspect_ratio> <out_dir> <escena1> [escena2 ...]" >&2
  exit 1
fi

PROMPT_FILE="$1"; DURATION="$2"; RESOLUTION="$3"; ASPECT="$4"; OUT_DIR="$5"; shift 5
if [ ! -f "$PROMPT_FILE" ]; then echo "✖ No existe el prompt: $PROMPT_FILE" >&2; exit 1; fi
mkdir -p "$OUT_DIR"

echo "▶ Subiendo $# escena(s) de referencia (en orden)…"
URLS=()
for img in "$@"; do
  if [[ "$img" == http* ]]; then
    URLS+=("$img")
  else
    if [ ! -f "$img" ]; then echo "✖ No existe la escena: $img" >&2; exit 1; fi
    url=$("$HERE/ws_api.sh" upload "$img" | tail -1)
    if [ -z "$url" ]; then echo "✖ Falló la subida de: $img" >&2; exit 1; fi
    URLS+=("$url")
  fi
done
IMAGES_JSON=$(printf '%s\n' "${URLS[@]}" | jq -R . | jq -s .)

PAYLOAD="$OUT_DIR/video_payload.json"
jq -n --rawfile p "$PROMPT_FILE" --argjson d "$DURATION" --arg r "$RESOLUTION" --arg ar "$ASPECT" \
  --argjson imgs "$IMAGES_JSON" \
  '{prompt:($p|rtrimstr("\n")), duration:$d, resolution:$r, aspect_ratio:$ar, generate_audio:true, reference_images:$imgs, enable_web_search:false}' \
  > "$PAYLOAD"

echo "▶ Generando video final con bytedance/seedance-2.0-fast/text-to-video-turbo (${DURATION}s, ${RESOLUTION}, ${ASPECT})…"
"$HERE/ws_api.sh" run "bytedance/seedance-2.0-fast/text-to-video-turbo" "$PAYLOAD" "$OUT_DIR"
echo "✔ Listo. Revisa el video en: $OUT_DIR"
