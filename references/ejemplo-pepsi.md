# Ejemplo de referencia validado — Pepsi (producto físico)

Este archivo documenta un caso completo ya corrido con este skill, de principio a fin, incluyendo las correcciones que se hicieron sobre la marcha. Úsalo como plantilla de tono y nivel de detalle esperado en cada paso.

---

## Caso: PEPSI BLACK — 6 escenas, 12 segundos, con voz en off

### Input
- Foto: lata de Pepsi Black (aluminio negro mate, logo circular rojo/blanco/azul, "MÁXIMO SABOR®", "BLACK")
- Escenas: 6 (12s)
- Voz en off: Sí — masculina, tono confiado/directo

### PRODUCT LOCK
```
PEPSI BLACK can — matte/satin black aluminum body, tapered neck with metallic silver rim, 
circular logo with red top arc and navy blue bottom arc, "PEPSI" in bold black letters on 
white curved band, "MÁXIMO SABOR®" in white text above the logo, "BLACK" in bold white text 
below the logo.
```

### Concepto
"El sabor no pide permiso." — intensidad y carácter, no "versión ligera".

### Guion (verificado contra el límite de palabras)
Límite: 12s × 2 palabras/seg = máx. 24 palabras.
> "Esto no es una versión ligera. Es sabor sin filtro, sin disculpas. Pepsi Black. Máximo sabor."
Conteo: 16 palabras → dentro del límite.

### Storyboard (6 escenas)
1. Lata en superficie negra reflectante, humo sutil, luz dramática lateral
2. Macro de gota de condensación deslizándose
3. Macro del abre-fácil abriéndose
4. Burbujas oscuras estallando en cámara lenta
5. Lata girando en el aire con splash negro/rojo/azul
6. Lata centrada, fondo limpio, cierre con CTA

### Prompt de imagen (storyboard, sin etiquetas quemadas)
Ver plantilla completa en `SKILL.md`, Paso 6. Punto crítico: **nunca pedir "ESCENA N" quemado dentro del panel** — se identifica por posición al recortar.

### Recorte
```bash
python scripts/crop_storyboard.py storyboard_pepsi_black.png 3 2 ./escenas_pepsi_black
```
Resultado: `escena_1.png` ... `escena_6.png`, sin etiquetas de texto.

### Prompt de video (referencias múltiples + voz en off)
Ver plantilla completa en `SKILL.md`, Paso 8. Incluye:
- 6 imágenes referenciadas como `[Image1]`...`[Image6]`
- Timestamps de 2s por escena (00:00–00:02, 00:02–00:04, ...)
- Bloque de voz en off en español, masculina, tono confiado
- Bloque PRODUCT LOCK repetido para consistencia

---

## Errores ya identificados y resueltos (no repetir)

| Error | Causa | Fix aplicado |
|---|---|---|
| El video animaba el grid completo hasta el segundo 2 | La imagen de referencia es el frame 0 literal del modelo — no hay redacción de prompt que lo evite | Recortar el storyboard en imágenes individuales por código antes de generar video |
| Las etiquetas "ESCENA N" aparecían en el video final | Estaban quemadas dentro de cada panel del storyboard | El prompt de imagen ahora prohíbe explícitamente etiquetas/texto dentro de los paneles; la identificación es por posición del recorte |
| Generar 6 clips separados de 2s rompía (mínimo de duración, audio inconsistente) | Los modelos de video tienen duración mínima por clip y generan audio por separado en cada uno | Una sola generación con las 6 imágenes como referencias múltiples etiquetadas, pidiendo la duración total de una vez |
| Voz en off sonaba "adivinada" o no se sabía si el usuario la quería | El skill no preguntaba explícitamente | Paso 1 pregunta siempre: número de escenas, si quiere voz en off, y si sí, género/tono |
| Riesgo de que el guion hablado no cupiera en la duración del video | No había regla de longitud de guion | Fórmula fija: máx. ~2 palabras por segundo de duración total del video |
