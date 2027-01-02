#!/usr/bin/env python3
"""Empaqueta fotogramas renderizados en un atlas estilo Age of Empires II.

Entrada: carpeta con PNG con transparencia, nombrados
    <animacion>_<rumbo:02d>_<fotograma:03d>.png
Ejemplo: walk_07_012.png

Salida:
    atlas.png              atlas con todos los fotogramas
    atlas.json             rects, rumbos y ritmo (fps) de cada animacion
    atlas_palette.png      version cuantizada a 256 colores (opcional)
    player_mask.png        mascara del color de jugador (opcional)

Uso, desde la raiz del repositorio:
    python3 game/scripts/tools/quantize_and_atlas.py frames/ salida/ \
        --player-color 0000FF --fps idle=8 --fps walk=13.33

Requiere Pillow y numpy: pip install pillow numpy

Cada animacion puede declarar su propio ritmo con --fps, repetible. El motor
lo usa para reproducirla al tiempo exacto que espera la simulacion: el paso
dura 0.600 s con 8 fotogramas a 13.33 fps, no con el ritmo por defecto.
"""

from __future__ import annotations

import argparse
import json
import re
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

PATRON = re.compile(r"^(?P<anim>[a-zA-Z0-9]+)_(?P<rumbo>\d{2})_(?P<frame>\d{3})\.png$")


def cargar_fotogramas(carpeta: Path) -> dict:
    """Devuelve {animacion: {rumbo: [(indice, ruta), ...]}} ordenado."""
    datos: dict = {}
    for ruta in sorted(carpeta.glob("*.png")):
        m = PATRON.match(ruta.name)
        if not m:
            continue
        anim = m.group("anim")
        rumbo = int(m.group("rumbo"))
        frame = int(m.group("frame"))
        datos.setdefault(anim, {}).setdefault(rumbo, []).append((frame, ruta))
    for anim in datos:
        for rumbo in datos[anim]:
            datos[anim][rumbo].sort(key=lambda par: par[0])
    return datos


def cuantizar(imagen: Image.Image, colores: int = 256) -> Image.Image:
    """Cuantiza respetando alfa: el RGB se reduce, el alfa se conserva intacto."""
    rgba = imagen.convert("RGBA")
    alfa = rgba.getchannel("A")
    rgb = rgba.convert("RGB")
    reducida = rgb.quantize(colors=colores, method=Image.MEDIANCUT, dither=Image.NONE)
    salida = reducida.convert("RGBA")
    salida.putalpha(alfa)
    return salida


def mascara_color_jugador(imagen: Image.Image, clave: tuple[int, int, int], tolerancia: int) -> Image.Image:
    """Genera una mascara blanca donde el pixel coincide con el color de jugador."""
    rgba = np.array(imagen.convert("RGBA"), dtype=np.int16)
    objetivo = np.array(clave, dtype=np.int16)
    distancia = np.abs(rgba[:, :, :3] - objetivo).max(axis=2)
    coincide = (distancia <= tolerancia) & (rgba[:, :, 3] > 0)
    salida = np.zeros((*coincide.shape, 4), dtype=np.uint8)
    salida[coincide] = (255, 255, 255, 255)
    return Image.fromarray(salida, "RGBA")


def sombra_suave(imagen: Image.Image, opacidad: float, desenfoque: int) -> Image.Image:
    """Extrae una capa de sombra a partir del alfa, para teñirla en el motor."""
    alfa = imagen.convert("RGBA").getchannel("A")
    if desenfoque > 0:
        alfa = alfa.filter(ImageFilter.GaussianBlur(desenfoque))
    alfa = alfa.point(lambda v: int(v * opacidad))
    capa = Image.new("RGBA", imagen.size, (0, 0, 0, 0))
    capa.putalpha(alfa)
    return capa


def recortar_uniforme(fotogramas: list[tuple[str, Image.Image]], margen: int = 2):
    """Recorta todos los fotogramas con la misma caja: la unión de sus zonas
    opacas. Recortar cada uno por su cuenta haría que la unidad temblara al
    cambiar de fotograma, porque cambiaría el punto de anclaje."""
    caja = None
    for _, imagen in fotogramas:
        alfa = imagen.getchannel("A")
        limites = alfa.getbbox()
        if limites is None:
            continue
        caja = limites if caja is None else (
            min(caja[0], limites[0]), min(caja[1], limites[1]),
            max(caja[2], limites[2]), max(caja[3], limites[3]),
        )
    if caja is None:
        return fotogramas
    izquierda = max(caja[0] - margen, 0)
    arriba = max(caja[1] - margen, 0)
    derecha = max(caja[2] + margen, 0)
    abajo = max(caja[3] + margen, 0)
    recortados = []
    for clave, imagen in fotogramas:
        recortados.append((clave, imagen.crop((izquierda, arriba, derecha, abajo))))
    return recortados


def empaquetar(fotogramas: list[tuple[str, Image.Image]], columnas: int, padding: int):
    """Coloca los fotogramas en una rejilla y devuelve el atlas y sus rects."""
    if not fotogramas:
        raise SystemExit("No hay fotogramas que empaquetar")
    ancho_celda = max(im.width for _, im in fotogramas) + padding * 2
    alto_celda = max(im.height for _, im in fotogramas) + padding * 2
    columnas = max(1, min(columnas, len(fotogramas)))
    filas = (len(fotogramas) + columnas - 1) // columnas
    atlas = Image.new("RGBA", (ancho_celda * columnas, alto_celda * filas), (0, 0, 0, 0))
    rects = {}
    for indice, (clave, imagen) in enumerate(fotogramas):
        col = indice % columnas
        fila = indice // columnas
        x = col * ancho_celda + padding
        y = fila * alto_celda + padding
        atlas.paste(imagen, (x, y), imagen)
        rects[clave] = {"x": x, "y": y, "w": imagen.width, "h": imagen.height}
    return atlas, rects


def ritmos(lista: list[str]) -> dict[str, float]:
    """Convierte una lista de ANIM=FPS en un diccionario validado."""
    valores: dict[str, float] = {}
    for item in lista:
        nombre, separador, texto = item.partition("=")
        nombre = nombre.strip()
        if not separador or not nombre:
            raise SystemExit(f"--fps espera ANIM=FPS, no {item!r}")
        try:
            valor = float(texto)
        except ValueError:
            raise SystemExit(f"--fps {item!r}: {texto!r} no es un numero") from None
        if valor <= 0:
            raise SystemExit(f"--fps {item!r}: el ritmo tiene que ser mayor que cero")
        valores[nombre] = valor
    return valores


def main() -> None:
    parser = argparse.ArgumentParser(description="Empaqueta sprites direccionales en atlas con metadatos")
    parser.add_argument("entrada", type=Path, help="Carpeta con los PNG renderizados")
    parser.add_argument("salida", type=Path, help="Carpeta de salida")
    parser.add_argument("--columnas", type=int, default=8, help="Columnas del atlas")
    parser.add_argument("--padding", type=int, default=2, help="Margen por celda en px")
    parser.add_argument("--player-color", default=None, help="Color clave de jugador en hex, ej. 0000FF")
    parser.add_argument("--tolerancia", type=int, default=12, help="Tolerancia del color clave")
    parser.add_argument("--paleta", type=int, default=0, help="Cuantizar a N colores (0 = no cuantizar)")
    parser.add_argument("--sombra", action="store_true", help="Generar capa de sombra suave")
    parser.add_argument("--sin-recorte", action="store_true", help="No recortar los márgenes transparentes")
    parser.add_argument(
        "--fps",
        action="append",
        default=[],
        metavar="ANIM=FPS",
        help="Ritmo de una animacion en fotogramas por segundo; repetible",
    )
    parser.add_argument(
        "--fps-archivo",
        type=Path,
        default=None,
        help="JSON con el ritmo por animacion (por defecto, <entrada>/fps.json si existe)",
    )
    args = parser.parse_args()

    datos = cargar_fotogramas(args.entrada)
    if not datos:
        raise SystemExit(f"No se encontraron fotogramas con el patron esperado en {args.entrada}")

    ruta_fps = args.fps_archivo if args.fps_archivo is not None else args.entrada / "fps.json"
    ritmo_por_anim: dict[str, float] = {}
    if ruta_fps.is_file():
        manifiesto = json.loads(ruta_fps.read_text(encoding="utf-8"))
        if not isinstance(manifiesto, dict):
            raise SystemExit(f"{ruta_fps} debe contener un objeto con animacion -> fps")
        for anim, valor in manifiesto.items():
            fps = float(valor)
            if fps <= 0:
                raise SystemExit(f"fps de {anim} en {ruta_fps} tiene que ser mayor que cero")
            ritmo_por_anim[str(anim)] = fps
    ritmo_por_anim.update(ritmos(args.fps))
    desconocidas = sorted(set(ritmo_por_anim) - set(datos))
    if desconocidas:
        raise SystemExit(f"Hay --fps para animaciones que no existen: {', '.join(desconocidas)}")

    args.salida.mkdir(parents=True, exist_ok=True)

    secuencia: list[tuple[str, Image.Image]] = []
    metadatos: dict = {"animaciones": {}, "rumbos": sorted({r for a in datos.values() for r in a})}
    for anim in sorted(datos):
        entrada: dict = {"rumbos": {}}
        if anim in ritmo_por_anim:
            entrada["fps"] = ritmo_por_anim[anim]
        metadatos["animaciones"][anim] = entrada
        for rumbo in sorted(datos[anim]):
            claves = []
            for frame, ruta in datos[anim][rumbo]:
                clave = f"{anim}_{rumbo:02d}_{frame:03d}"
                secuencia.append((clave, Image.open(ruta).convert("RGBA")))
                claves.append(clave)
            entrada["rumbos"][str(rumbo)] = claves

    if not args.sin_recorte:
        secuencia = recortar_uniforme(secuencia, args.padding)
    atlas, rects = empaquetar(secuencia, args.columnas, args.padding)
    atlas.save(args.salida / "atlas.png")
    metadatos["rects"] = rects
    metadatos["atlas"] = {"ancho": atlas.width, "alto": atlas.height, "columnas": args.columnas}
    (args.salida / "atlas.json").write_text(json.dumps(metadatos, indent=2, ensure_ascii=False), encoding="utf-8")

    if args.paleta > 0:
        cuantizar(atlas, args.paleta).save(args.salida / "atlas_palette.png")

    if args.player_color:
        clave = tuple(int(args.player_color[i : i + 2], 16) for i in (0, 2, 4))
        mascara_color_jugador(atlas, clave, args.tolerancia).save(args.salida / "player_mask.png")

    if args.sombra:
        sombra_suave(atlas, 0.45, 6).save(args.salida / "shadow_mask.png")

    print(f"Atlas {atlas.width}x{atlas.height} con {len(secuencia)} fotogramas en {args.salida}")


if __name__ == "__main__":
    main()
