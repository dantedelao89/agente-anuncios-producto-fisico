---
name: agente-anuncios-producto-fisico
description: Genera un anuncio en video completo para un producto físico a partir de una sola foto — propone un storyboard (iterando hasta que el usuario lo aprueba), genera la lámina real con openai/gpt-image-2/edit usando la foto del producto como referencia, la recorta automáticamente por código en escenas individuales, y genera el video final real con bytedance/seedance-2.0-fast/text-to-video-turbo usando esas escenas recortadas como reference_images (previa aprobación explícita del prompt de video). Pregunta siempre cuántas escenas quiere el usuario y si quiere voz en off (y en ese caso, género y tono de voz), ajustando el guion hablado a la duración exacta del video; una vez aprobada la lámina de storyboard, encadena recorte + armado del prompt de video automáticamente y solo pausa para que el usuario apruebe ese prompt final antes de generar. Usar SIEMPRE que Dante suba una foto de un producto físico y pida crear un anuncio en video, un storyboard, una secuencia de escenas animadas, o diga cosas como "hazme el video de este producto", "prompt de video para [producto]", "storyboard para anuncio", "anímame este producto". Entrega siempre: la lámina de storyboard generada y aprobada, el recorte en escenas individuales, el prompt de video aprobado, y el video final ya generado. NO usar para servicios sin producto físico ni para anuncios protagonizados por un personaje/influencer (eso requiere character-creator primero). NO usar para ads de imagen estática única sin video (eso es ads-estilo-lujo).
---

# Ads Storyboard Producto

Convierte la foto de un producto físico en un anuncio de video completo, siguiendo un proceso fijo de 9 pasos con 3 gates de aprobación (storyboard en texto → lámina generada con `gpt-image-2/edit` → prompt de video final) y entregando siempre la imagen generada, el recorte automático y el **video final ya generado** con `bytedance/seedance-2.0-fast/text-to-video-turbo`.

## Cuándo usar este skill

El usuario sube una foto de un producto físico (bebida, cosmético, perfume, suplemento, gadget, ropa, etc.) y quiere un anuncio en **video**, no solo una imagen estática. Si el usuario ya tiene el producto pero solo quiere una imagen fija de anuncio (sin video), usar `ads-estilo-lujo` en su lugar.

## 🔑 Configuración (API key — SIN instalar el CLI)

La generación de la lámina de storyboard (Paso 6) y del video final (Paso 8) usa la **API de Wavespeed** vía `scripts/ws_api.sh` (curl). **No hace falta el CLI.** La llave se lee de `WAVESPEED_API_KEY` (variable de entorno o `.env`):
1. Copia `.env.example` → `.env` (en la raíz de la skill o del proyecto).
2. Pega tu `WAVESPEED_API_KEY` (empieza con `wsk_`); consíguela en `https://wavespeed.ai/dashboard` → API Keys.
3. Listo. `ws_api.sh` busca el `.env` en el cwd, la raíz de la skill o el proyecto; el `.env` real va en `.gitignore` (nunca se comparte).

## 📁 Recursos de la skill

- `scripts/ws_api.sh` — cliente de la API de Wavespeed por curl (`balance` · `upload <archivo>` · `run <model> <payload.json> <out_dir>`).
- `scripts/gen_storyboard_image.sh` — genera la lámina de storyboard con `openai/gpt-image-2/edit`, pasando la foto del producto subida por el usuario como imagen de referencia (Paso 6).
- `scripts/crop_storyboard.py` — recorta la lámina aprobada en `escena_1.png`...`escena_N.png` por posición (Paso 7).
- `scripts/gen_final_video.sh` — genera el video final con `bytedance/seedance-2.0-fast/text-to-video-turbo`, usando las escenas recortadas como `reference_images` (Paso 8).

## Hallazgos validados (no reabrir estas decisiones sin evidencia nueva)

1. **Un modelo de imagen-a-video usa la imagen de referencia como frame 0 literal.** No hay redacción de prompt que lo evite — si subes un grid completo, va a animar el grid. Por eso el storyboard NUNCA se sube directo al modelo de video.
2. **Las etiquetas de texto ("ESCENA 1", "ESCENA 2"...) no deben quemarse dentro de los paneles.** Se identifican por posición vía el script de recorte (orden de lectura: izquierda a derecha, arriba a abajo).
3. **Modelos como Seedance 2.0/2.5 aceptan múltiples imágenes de referencia etiquetadas ([Image1], [Image2]...) en una sola generación.** Esta es la forma correcta de animar varias escenas — no generar clips separados por escena.
4. **No generar clips separados por escena.** Rompe por el mínimo de duración por clip y cada clip trae su propio audio, generando inconsistencia al unirlos. Siempre se pide la duración total en UNA sola generación.
5. **Seedance genera audio nativo en la misma pasada que el video** (voz/diálogo, efectos de sonido, música) — incluye español como idioma soportado con sincronización de voz.
6. **Nunca pedirle a Seedance que genere texto en pantalla (text overlays, títulos, CTAs quemados).** El modelo renderiza mal el texto (letras deformadas, palabras mal escritas/cortadas — ej. "TU MELANA" en vez de "TU MELENA", "ACTIVÉ" en vez de "ACTIVEÉ"). El prompt de video (Paso 8) NUNCA debe incluir bloques de "Text overlay fades in" — el mensaje va solo por la voz en off (o, si no hay voz en off, queda implícito en la narrativa visual) y por el texto real ya impreso en el producto dentro de las imágenes de referencia. Si Dante quiere texto en pantalla, se agrega en post-producción, no generado por el modelo de video.

## Regla de duración (crítica, no negociable)

- Cada escena dura **exactamente 2 segundos** dentro del video final.
- **Duración total = número de escenas × 2 segundos.**
- Límite máximo: **15 segundos** → máximo **7 escenas** (14s).
- Si el usuario pide más de 7 escenas: avisar explícitamente que el máximo es 7 (14s) y detenerse ahí.
- Si no especifica cuántas escenas, preguntar antes de continuar. Sugerir 4 (8s) o 6 (12s) como defaults razonables.

## Regla de voz en off (crítica, no negociable)

**Siempre preguntar, nunca asumir:**
1. "¿Quieres que el anuncio tenga voz en off?" (Sí / No)
2. Si es **Sí**: "¿Voz masculina o femenina?" y "¿Qué tono quieres? (cálido/cercano, enérgico, autoritario/premium, neutro-informativo, etc.)"
3. Si es **No**: el prompt de video debe indicar explícitamente que NO hay diálogo ni voz — solo música/SFX ambientales — para evitar que el modelo invente una voz por defecto.

**Límite de palabras del guion hablado — depende de la duración total, no del número de escenas:**
- Regla práctica: **máximo ~2 palabras por segundo de video** en español, dejando margen para pausas naturales.
- Fórmula: `palabras_máximas ≈ duración_total_segundos × 2`
- Ejemplos: video de 8s → máx. ~16 palabras. Video de 12s → máx. ~24 palabras. Video de 14s → máx. ~28 palabras.
- Si el guion (Hook + Cuerpo + CTA hablados) excede ese límite, **recortarlo antes de entregar el prompt** — nunca entregar un guion que no quepa en la duración, porque la narración va a sonar acelerada o se va a cortar.
- Si el usuario pidió voz en off pero el producto/escena no tiene a nadie hablando a cámara (solo producto), tratarlo como **narración en off** (sin sincronización labial) — es más simple y confiable que diálogo con lip-sync.

## Proceso — 9 pasos fijos

### Paso 1 — Input: foto + número de escenas + voz en off
El usuario sube la foto del producto. Si no hay foto adjunta, pedirla antes de continuar.

Preguntar (si no fue especificado ya), en este orden:
1. **"¿Cuántas escenas quieres que tenga tu storyboard?"** (2 a 7)
2. **"¿Quieres que el anuncio tenga voz en off?"** (Sí / No)
3. Si Sí: **"¿Voz masculina o femenina, y con qué tono?"**

### Paso 2 — Análisis del producto → PRODUCT LOCK
Extraer de la foto: geometría, material/acabado, colores exactos, branding (logotipo, tipografía, textos visibles — copiar tal cual aparecen), y categoría (para inferir tono emocional).

Con esto se arma el bloque **PRODUCT LOCK**, reutilizado textualmente en el Paso 6 y el Paso 8.

### Paso 3 — Concepto / Ángulo
Una sola frase que capture la emoción central del anuncio. No pasar al Paso 4 sin esta frase definida.

### Paso 4 — Guión corto (ajustado a duración y a voz en off)
Tres bloques mapeados sobre las N escenas: **Hook** (primera escena) → **Cuerpo** (escenas intermedias) → **CTA** (última escena).

Si hay voz en off: el guion hablado debe respetar el límite de palabras del video (ver "Regla de voz en off"). Verificar el conteo de palabras antes de continuar; si excede, recortar.

Si no hay voz en off: el guion son solo textos en pantalla (overlays), sin restricción de palabras por segundo tan estricta, pero igual mantenerlos cortos y legibles (máx. ~6-8 palabras por escena).

### Paso 5 — Storyboard (propuesta en texto) → GATE 1

Desglosar en N escenas de 2 segundos cada una. Patrón que funciona bien para bebidas/consumibles con 4-6 escenas: presentación fría del producto → macro de detalle/textura → apertura/interacción → movimiento dinámico → cierre con CTA.

Muestra esta propuesta como **tabla numerada (escena → descripción)** y **pide aprobación explícita** antes de generar ninguna imagen — iterar aquí es gratis, iterar en Paso 6 gasta créditos de Wavespeed.

**Si Dante no la acepta:** pregunta qué no le convence (ritmo, orden, falta de una toma específica, tono) y genera una **propuesta de storyboard alternativa** (otra secuencia de N escenas). Repite este ciclo — nueva propuesta en texto tras cada rechazo — hasta que apruebe explícitamente una versión. No avances al Paso 6 sin ese "sí" explícito.

### Paso 6 — Generar la lámina de storyboard (imagen real) → GATE 2

Con la propuesta de texto ya aprobada, arma el prompt de imagen:

```
Use the uploaded product as main subject in every panel. The product is a [PRODUCT LOCK completo]. 
Keep the product design, logo, text and colors 100% identical across all panels, 
do not alter, simplify or invent any detail.

Create a professional [N]-panel commercial storyboard sheet, grid layout ([columnas]x[filas]). 
Do NOT add any text labels, panel numbers, or captions inside or on top of the panels — 
each panel must show only the pure scene content. Consistent [estilo de iluminación/color 
grading] across all panels.

PANEL 1: [descripción de la escena 1].
PANEL 2: [descripción de la escena 2].
[... un bloque PANEL por cada escena intermedia ...]
PANEL [N]: [descripción de la escena final].

Ultra realistic 8K sharp focus, [aesthetic acorde a la categoría del producto].
```

Guarda ese prompt en un archivo y genera la lámina real con `openai/gpt-image-2/edit`, pasando la foto del producto que subió el usuario como imagen de referencia:

```bash
scripts/gen_storyboard_image.sh <prompt_file> <foto_producto> <aspect_ratio> <out_dir>
```

Muestra la imagen resultante **embebida en el chat (Read del archivo) y como link markdown a su ruta** (para que Dante pueda abrirla directo desde el archivo) y **pide aprobación explícita** de la lámina generada:
1. ¿El producto salió idéntico (logo, colores, texto de marca) a la foto original?
2. ¿Los N paneles corresponden a las escenas aprobadas en el Paso 5, sin etiquetas de texto quemadas?

**Si Dante no la acepta:** ajusta el prompt (reforzar el PRODUCT LOCK, corregir el panel problemático, cambiar el grid) y vuelve a correr `gen_storyboard_image.sh` — nueva propuesta de imagen. Repite hasta que apruebe explícitamente.

**Si la aprueba:** encadena automáticamente el Paso 7 y el armado del prompt del Paso 8 **en el mismo turno, sin pedir un OK intermedio entre ellos** — el recorte es determinista/gratis y armar el prompt no gasta créditos. La única pausa que le queda a Dante es aprobar el prompt de video final (GATE 3, Paso 8) antes de la generación real, que sí gasta crédito.

### Paso 7 — Recorte automático por código
Ejecutar `scripts/crop_storyboard.py` inmediatamente después de aprobar la lámina, sin pedir permiso aparte:

```bash
python scripts/crop_storyboard.py <ruta_storyboard> <columnas> <filas> <carpeta_salida>
```

Genera `escena_1.png` ... `escena_N.png` en orden de lectura. Recorte determinista por coordenadas — nunca regenerar los paneles con IA en este paso.

### Paso 8 — Video final (prompt en revisión → GATE 3 → generación real)

Con las N escenas ya recortadas (Paso 7), arma el prompt de video de una vez (usando lo ya definido en el Paso 1: número de escenas, voz en off sí/no, género/tono) — **no vuelvas a preguntar si quiere generar el video ni a reconfirmar la voz en off**; solo se pregunta una cosa en este paso: la aprobación del prompt final (ver abajo).

Arma el prompt de video (referencias múltiples etiquetadas + timestamps + PRODUCT LOCK + bloque de audio correspondiente):

```
References:
[Image1] = Escena 1 — [descripción corta]
[Image2] = Escena 2 — [descripción corta]
[... una línea por cada escena ...]
[Image[N]] = Escena [N] — [descripción corta]

Generate a single continuous [N×2]-second commercial video with synchronized audio, using each 
reference image as the anchor for its corresponding segment, in order. Do not blend or morph 
between references — treat each as a hard cut to a new shot.

00:00–00:02 — based on [Image1]: [descripción del movimiento de la escena 1].
00:02–00:04 — based on [Image2]: [descripción del movimiento de la escena 2].
[... un bloque por cada escena intermedia ...]
[(N-1)×2]:00–[N×2]:00 — based on [Image[N]]: [descripción del movimiento de la escena final].

Do NOT generate any on-screen text, captions, subtitles, titles, logos or graphic overlays 
anywhere in the video — no new text of any kind should appear. The only text visible must be 
the text physically printed on the product itself, exactly as shown in the reference images.

PRODUCT LOCK: [PRODUCT LOCK completo, repetido]. Keep the product design, logo, text and 
colors 100% identical across all references throughout the video.

[BLOQUE CONDICIONAL — solo si el usuario pidió voz en off]:
Voiceover narration in Spanish (Latin American accent), [masculina/femenina], [tono especificado]: 
"[guion completo, verificado que cabe en N×2 segundos a ~2 palabras/segundo]"

[BLOQUE CONDICIONAL — solo si el usuario NO pidió voz en off]:
No dialogue, no voiceover, no spoken words. Only ambient sound effects and background music 
matching the mood of the product category.

Cinematic commercial pacing, hard cuts between segments, cohesive lighting and color grading, 
vertical 9:16 output.
```

Muestra este prompt completo y **pide aprobación explícita antes de generar** ("¿apruebas este prompt para generar el video ya?"). Si Dante pide cambios (ajustar un timestamp, el guion hablado, el PRODUCT LOCK, etc.), corrige el prompt y vuelve a mostrarlo — repite hasta que lo apruebe.

Una vez aprobado, genera el video real con `scripts/gen_final_video.sh`, pasando las escenas recortadas del Paso 7 **en el mismo orden** en que aparecen como `[Image1]`...`[Image[N]]` dentro del prompt:

```bash
scripts/gen_final_video.sh <prompt_file> <duration_segundos> <resolution> <aspect_ratio> <out_dir> escena_1.png escena_2.png ... escena_N.png
```

`duration_segundos` = N×2 (ver "Regla de duración"). `aspect_ratio` por default `9:16` (vertical), salvo que Dante pida otro formato.

### Paso 9 — Entrega
Entregar siempre: **la lámina de storyboard generada y aprobada** + **el prompt de imagen usado (sin etiquetas quemadas)** + **el recorte ejecutado (N archivos)** + **el prompt de video aprobado** + **el video final generado**.

## Notas y reglas de consistencia

- **No te saltes los gates de aprobación (Paso 5, Paso 6 y Paso 8)** — cada corrida de `gen_storyboard_image.sh` o `gen_final_video.sh` gasta créditos reales de Wavespeed (el video es el gasto más alto); itera en texto (Paso 5) antes de generar imagen, no pases al recorte (Paso 7) sin aprobar la lámina generada, y no generes el video (Paso 8) sin el "sí" explícito de Dante sobre el prompt final.
- El bloque PRODUCT LOCK debe copiarse **textualmente igual** entre el Paso 6 y el Paso 8.
- Todos los textos en pantalla y la voz en off van en **español**, ya que es el público de ICM.
- Nunca superar 7 escenas / 14 segundos.
- Nunca pedir etiquetas de texto quemadas dentro de los paneles del storyboard.
- Nunca pedirle al modelo de video (Seedance) que genere texto/overlays/CTAs en pantalla — los renderiza mal (palabras deformadas o mal escritas). El prompt de video siempre debe incluir la instrucción explícita de no generar texto en pantalla.
- Nunca asumir si el usuario quiere voz en off — siempre preguntar explícitamente, y si es sí, siempre preguntar género y tono.
- Nunca entregar un guion de voz en off que exceda ~2 palabras/segundo de la duración total del video.
- Si el texto de branding en la foto no es 100% legible, preguntar al usuario antes de inventarlo.

## Ejemplo de referencia (validado end-to-end, incluyendo generación de video real)

Ver `references/ejemplo-pepsi.md` para el caso completo (Pepsi lata azul y Pepsi Black) con los 9 pasos, el recorte real ejecutado, y el prompt de video final que produjo un resultado correcto.
