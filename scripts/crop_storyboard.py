"""
Recorta una lámina de storyboard (grid de N paneles) en imágenes individuales limpias,
sin depender de etiquetas de texto — se identifican por posición (orden de lectura:
izquierda a derecha, arriba a abajo).

Uso:
    python crop_storyboard.py <ruta_imagen> <columnas> <filas> <carpeta_salida>

Ejemplo (grid de 6 escenas, 3 columnas x 2 filas):
    python crop_storyboard.py storyboard.png 3 2 ./escenas
"""

import sys
from pathlib import Path
from PIL import Image


def crop_storyboard(image_path: str, cols: int, rows: int, output_dir: str) -> list[str]:
    img = Image.open(image_path)
    w, h = img.size
    cw, ch = w // cols, h // rows

    out_path = Path(output_dir)
    out_path.mkdir(parents=True, exist_ok=True)

    saved = []
    n = 1
    for r in range(rows):
        for c in range(cols):
            # último panel de cada fila/columna toma el remanente de pixeles
            right = (c + 1) * cw if c < cols - 1 else w
            bottom = (r + 1) * ch if r < rows - 1 else h
            box = (c * cw, r * ch, right, bottom)

            panel = img.crop(box)
            file_path = out_path / f"escena_{n}.png"
            panel.save(file_path)
            saved.append(str(file_path))
            n += 1

    return saved


if __name__ == "__main__":
    if len(sys.argv) != 5:
        print("Uso: python crop_storyboard.py <ruta_imagen> <columnas> <filas> <carpeta_salida>")
        sys.exit(1)

    image_path, cols, rows, output_dir = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), sys.argv[4]
    files = crop_storyboard(image_path, cols, rows, output_dir)

    print(f"{len(files)} escenas recortadas:")
    for f in files:
        print(f" - {f}")
