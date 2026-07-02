#!/usr/bin/env bash
# ws_api.sh — cliente mínimo de la API de Wavespeed por curl (SIN el CLI).
# Lee la llave de WAVESPEED_API_KEY (variable de entorno) o de un .env.
# Así la skill es compartible: el usuario solo pega su llave en .env (ver .env.example).
#
# Subcomandos:
#   ws_api.sh balance
#   ws_api.sh upload <archivo>                         -> imprime la URL (download_url)
#   ws_api.sh run <model> <payload.json> <out_dir>     -> submit + poll + descarga outputs; imprime rutas
#
# API: base https://api.wavespeed.ai
#   POST /api/v3/media/upload/binary   (multipart file)        -> {data:{download_url}}
#   POST /api/v3/{model}               (json = inputs)         -> {data:{id}}
#   GET  /api/v3/predictions/{id}/result                       -> {data:{status,outputs[],error}}
set -euo pipefail

BASE="${WAVESPEED_BASE_URL:-https://api.wavespeed.ai}"
SKILL_ROOT="$(cd "$(dirname "$0")/.." && pwd)"

load_key() {
  if [ -n "${WAVESPEED_API_KEY:-}" ]; then printf '%s' "$WAVESPEED_API_KEY"; return; fi
  # busca un .env: cwd → raíz de la skill → carpeta padre (proyecto)
  local c k
  for c in "./.env" "$SKILL_ROOT/.env" "../.env" "../../.env"; do
    if [ -f "$c" ]; then
      k=$(grep -E '^[[:space:]]*WAVESPEED_API_KEY[[:space:]]*=' "$c" | head -1 | sed 's/^[^=]*=//; s/^["'"'"' ]*//; s/["'"'"' ]*$//')
      if [ -n "$k" ]; then printf '%s' "$k"; return; fi
    fi
  done
  printf ''
}

KEY="$(load_key)"
if [ -z "$KEY" ]; then
  echo "✖ Falta WAVESPEED_API_KEY. Ponla como variable de entorno o en un .env (copia .env.example)." >&2
  echo "  Consíguela en https://wavespeed.ai/dashboard → API Keys." >&2
  exit 1
fi

cmd="${1:-}"; shift || true

case "$cmd" in
  balance)
    curl -sS "$BASE/api/v3/balance" -H "Authorization: Bearer $KEY" \
      | jq -r 'if .data.balance != null then "Balance: $" + (.data.balance|tostring) else (.message // "respuesta inesperada") end'
    ;;

  upload)
    FILE="${1:?uso: ws_api.sh upload <archivo>}"
    [ -f "$FILE" ] || { echo "✖ No existe: $FILE" >&2; exit 1; }
    resp=$(curl -sS -X POST "$BASE/api/v3/media/upload/binary" \
      -H "Authorization: Bearer $KEY" -F "file=@$FILE")
    url=$(printf '%s' "$resp" | jq -r '.data.download_url // empty')
    if [ -z "$url" ]; then echo "✖ Upload falló: $resp" >&2; exit 1; fi
    printf '%s\n' "$url"
    ;;

  run)
    MODEL="${1:?uso: ws_api.sh run <model> <payload.json> <out_dir>}"
    PAYLOAD="${2:?falta payload.json}"
    OUT_DIR="${3:?falta out_dir}"
    [ -f "$PAYLOAD" ] || { echo "✖ No existe payload: $PAYLOAD" >&2; exit 1; }
    mkdir -p "$OUT_DIR"

    sub=$(curl -sS -X POST "$BASE/api/v3/$MODEL" \
      -H "Authorization: Bearer $KEY" -H "Content-Type: application/json" \
      --data @"$PAYLOAD")
    id=$(printf '%s' "$sub" | jq -r '.data.id // empty')
    if [ -z "$id" ]; then echo "✖ Submit falló ($MODEL): $sub" >&2; exit 1; fi
    echo "  ▶ submit OK id=$id — esperando resultado…" >&2

    # poll hasta completed/failed (timeout ~10 min)
    waited=0; MAXW=600; DELAY=4
    outputs=""
    while [ "$waited" -lt "$MAXW" ]; do
      res=$(curl -sS "$BASE/api/v3/predictions/$id/result" -H "Authorization: Bearer $KEY")
      st=$(printf '%s' "$res" | jq -r '.data.status // empty')
      case "$st" in
        completed)
          outputs=$(printf '%s' "$res" | jq -r '.data.outputs[]?'); break ;;
        failed)
          echo "✖ Falló ($id): $(printf '%s' "$res" | jq -r '.data.error // "error desconocido"')" >&2; exit 1 ;;
        ""|created|processing)
          sleep "$DELAY"; waited=$((waited+DELAY)) ;;
        *)
          sleep "$DELAY"; waited=$((waited+DELAY)) ;;
      esac
    done
    if [ -z "$outputs" ]; then echo "✖ Timeout esperando $id" >&2; exit 1; fi

    # descargar cada output al out_dir
    i=1
    while IFS= read -r u; do
      [ -z "$u" ] && continue
      clean="${u%%\?*}"; ext="${clean##*.}"; [ "${#ext}" -gt 5 ] && ext="bin"
      dest="$OUT_DIR/output_${i}.${ext}"
      curl -sSL "$u" -o "$dest"
      echo "$dest"
      i=$((i+1))
    done <<< "$outputs"
    ;;

  *)
    echo "uso: ws_api.sh {balance | upload <archivo> | run <model> <payload.json> <out_dir>}" >&2
    exit 1 ;;
esac
