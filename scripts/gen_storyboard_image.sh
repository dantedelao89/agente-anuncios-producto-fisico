#!/usr/bin/env bash
# gen_storyboard_image.sh — genera la lámina de storyboard (grid de N paneles)
# usando openai/gpt-image-2/edit, con la foto del producto como imagen de referencia.
#
# Uso:
#   gen_storyboard_image.sh <prompt_file> <product_photo_or_url> <aspect_ratio> <out_dir>
#
#   prompt_file            archivo de texto con el prompt del storyboard (Paso 6 de SKILL.md,
#                          en inglés, SIN pedir etiquetas de texto quemadas en los paneles)
#   product_photo_or_url  ruta local o URL ya subida de la foto del producto
#   aspect_ratio           1:1 | 4:5 | 3:4 | 16:9 ... (según el grid de columnas x filas)
#   out_dir                carpeta destino (se crea si no existe)
#
# Modelo: openai/gpt-image-2/edit (Wavespeed API vía ws_api.sh; llave en .env/entorno).
# Cada llamada es una PROPUESTA de storyboard: si Dante no la aprueba, ajusta el prompt
# y vuelve a correr este script (nueva propuesta) hasta que apruebe — recién ahí se pasa
# a crop_storyboard.py.
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"

if [ "$#" -lt 4 ]; then
  echo "Uso: gen_storyboard_image.sh <prompt_file> <product_photo_or_url> <aspect_ratio> <out_dir>" >&2
  exit 1
fi

PROMPT_FILE="$1"; PRODUCT="$2"; ASPECT="$3"; OUT_DIR="$4"
if [ ! -f "$PROMPT_FILE" ]; then echo "✖ No existe el prompt: $PROMPT_FILE" >&2; exit 1; fi
mkdir -p "$OUT_DIR"

if [[ "$PRODUCT" == http* ]]; then
  PRODUCT_URL="$PRODUCT"
else
  if [ ! -f "$PRODUCT" ]; then echo "✖ No existe la foto del producto: $PRODUCT" >&2; exit 1; fi
  echo "▶ Subiendo foto del producto…"
  PRODUCT_URL=$("$HERE/ws_api.sh" upload "$PRODUCT" | tail -1)
  if [ -z "$PRODUCT_URL" ]; then echo "✖ Falló la subida de la foto del producto" >&2; exit 1; fi
fi
echo "  producto: $PRODUCT_URL"

# Defaults económicos (mismos que adimagen/gen_scene_images): medium + 1k.
QUALITY="${GPTIMAGE2_QUALITY:-medium}"
RESOLUTION="${GPTIMAGE2_RESOLUTION:-1k}"

PAYLOAD="$OUT_DIR/storyboard_payload.json"
jq -n --rawfile p "$PROMPT_FILE" --arg u "$PRODUCT_URL" --arg ar "$ASPECT" \
  --arg q "$QUALITY" --arg r "$RESOLUTION" \
  '{prompt:($p|rtrimstr("\n")), images:[$u], aspect_ratio:$ar, resolution:$r, quality:$q, output_format:"png"}' \
  > "$PAYLOAD"

echo "▶ Generando propuesta de storyboard con openai/gpt-image-2/edit…"
"$HERE/ws_api.sh" run "openai/gpt-image-2/edit" "$PAYLOAD" "$OUT_DIR"
echo "✔ Listo. Revisa la lámina en: $OUT_DIR"
echo "  Si Dante NO la aprueba: ajusta el prompt y vuelve a correr este script (nueva propuesta)."
echo "  Si la aprueba: sigue con scripts/crop_storyboard.py (Paso 7)."
