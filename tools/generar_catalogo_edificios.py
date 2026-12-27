#!/usr/bin/env python3
"""Genera game/scripts/data/building_catalog.gd desde los documentos de diseño.

Fuentes:
  docs/02_las_15_eras.md   tablas "Edificio | Huella | Función | Costo" por era
  docs/03_civilizaciones.md  líneas "- **Nombre** (NxN, era N): función" por civilización

Uso (desde cualquier directorio):
  python3 tools/generar_catalogo_edificios.py

Las rutas se calculan a partir de la ubicación de este archivo, así que no
depende de la máquina ni del directorio de trabajo. No editar el catálogo
generado a mano: cambiar los documentos o este script y volver a correrlo.
"""
import re
import unicodedata
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DOC2 = (ROOT / "docs" / "02_las_15_eras.md").read_text(encoding="utf-8").splitlines()
DOC3 = (ROOT / "docs" / "03_civilizaciones.md").read_text(encoding="utf-8").splitlines()
OUT = ROOT / "game" / "scripts" / "data" / "building_catalog.gd"

RES = {"C": "food", "M": "wood", "P": "stone", "O": "gold", "K": "knowledge",
       "Fe": "faith", "E": "energy", "Co": "fuel", "D": "data"}
DROP = {"comida": "food", "madera": "wood", "piedra": "stone", "oro": "gold",
        "pesca": "food", "conocimiento": "knowledge", "fe": "faith"}

CIVS = {"Egipcios": "egipcios", "Romanos": "romanos", "Griegos": "griegos", "Persas": "persas",
        "Cartagineses": "cartagineses", "Chinos": "chinos", "Indios": "indios", "Mayas": "mayas",
        "Aztecas": "aztecas", "Incas": "incas", "Mongoles": "mongoles", "Bizantinos": "bizantinos",
        "Vikingos": "vikingos", "Árabes / Califato": "arabes", "Otomanos": "otomanos",
        "Japoneses": "japoneses", "Coreanos": "coreanos", "Españoles": "espanoles",
        "Franceses": "franceses", "Británicos": "britanicos", "Alemanes": "alemanes",
        "Rusos": "rusos", "Estadounidenses": "estadounidenses", "Zulúes": "zulues"}


def slug(text):
    t = unicodedata.normalize("NFKD", text).encode("ascii", "ignore").decode()
    return re.sub(r"[^a-zA-Z0-9]+", "_", t.lower()).strip("_")


def parse_cost(text):
    cost = {}
    for amount, code in re.findall(r"(\d[\d\s\u00a0\u202f]*?)\s+(Fe|Co|[CMPOKED])\b", text):
        value = int(re.sub(r"\D", "", amount))
        cost[RES[code]] = cost.get(RES[code], 0) + value
    return cost


def parse_footprint(text):
    m = re.search(r"(\d+)\s*×\s*(\d+)", text)
    return int(m.group(1)) if m else 1


def parse_drop(text):
    if "Almacena todos los recursos" in text:
        return ["food", "wood", "stone", "gold"]
    kinds = []
    for m in re.finditer(r"(?:entrega|entregar|entrega de)\s+de\s+([^;,.(]+)", text):
        for part in re.split(r"\s+y\s+|,\s*", m.group(1)):
            key = DROP.get(part.strip().lower())
            if key and key not in kinds:
                kinds.append(key)
    m = re.search(r"Almacena (comida|madera|piedra|oro)", text)
    if m and DROP[m.group(1)] not in kinds:
        kinds.append(DROP[m.group(1)])
    return kinds


def parse_hp(text):
    m = re.search(r"(\d[\d\s\u00a0\u202f]*)\s+de vida", text)
    return int(re.sub(r"\D", "", m.group(1))) if m else None


def parse_pop(text):
    m = re.search(r"\+(\d+) de población", text)
    return int(m.group(1)) if m else 0


def collect_era_buildings():
    entries, seen, era, in_table = [], set(), 0, False
    for line in DOC2:
        if line.startswith("## Era "):
            era = int(re.match(r"## Era (\d+)", line).group(1))
            in_table = False
            continue
        if line.startswith("| Edificio | Huella | Función | Costo"):
            in_table = True
            continue
        if not in_table:
            continue
        if not line.startswith("|"):
            in_table = False
            continue
        cells = [c.strip() for c in line.strip().strip("|").split("|")]
        if len(cells) < 4 or set(cells[0]) <= {"-", " "}:
            continue
        name, huella, funcion, costo = cells[0], cells[1], cells[2], cells[3]
        bid = slug(name)
        if not bid or bid in seen:
            continue
        seen.add(bid)
        entries.append({
            "id": bid, "name": name, "civ": "", "era": era, "footprint": parse_footprint(huella),
            "cost": parse_cost(costo), "hp": parse_hp(funcion), "drop": parse_drop(funcion),
            "pop": parse_pop(funcion), "provisional": False,
        })
    return entries


def provisional_cost(footprint, era_n, era_buildings):
    """Costo de partida para un edificio único: promedio de los edificios de era
    con la misma huella y era no mayor, redondeado a 5. Vacío si no hay ninguno."""
    peers = [b for b in era_buildings if b["footprint"] == footprint and b["era"] <= era_n and b["cost"]]
    if not peers:
        return {}
    cost = {}
    for res in sorted({r for b in peers for r in b["cost"]}):
        values = [b["cost"].get(res, 0) for b in peers]
        avg = sum(values) / len(values)
        if avg > 0:
            cost[res] = max(5, int(round(avg / 5.0)) * 5)
    return cost


def collect_unique_buildings(seen, era_buildings):
    entries, civ = [], None
    for line in DOC3:
        m = re.match(r"## \d+\. (.+)$", line)
        if m:
            civ = CIVS.get(m.group(1).strip())
            continue
        if line.startswith("## "):
            civ = None
            continue
        if civ is None:
            continue
        m = re.match(r"- \*\*(.+?)\*\* \((\d+)×(\d+), era (\d+)\):\s*(.*)$", line)
        if not m:
            continue
        name, fp, era_n, funcion = m.group(1), int(m.group(2)), int(m.group(4)), m.group(5)
        bid = f"{civ}_{slug(name)}"
        if bid in seen:
            continue
        seen.add(bid)
        entries.append({
            "id": bid, "name": name, "civ": civ, "footprint": fp,
            "cost": provisional_cost(fp, era_n, era_buildings),
            "hp": parse_hp(funcion), "drop": parse_drop(funcion),
            "pop": parse_pop(funcion), "provisional": True,
        })
    return entries


def gd_string(s):
    return '"' + s.replace('"', '\\"') + '"'


def emit(entries):
    out = [
        "class_name BuildingCatalog",
        "extends RefCounted",
        "",
        "## Catálogo generado por tools/generar_catalogo_edificios.py desde",
        "## docs/02_las_15_eras.md (edificios de era) y docs/03_civilizaciones.md",
        "## (edificios únicos). No editar a mano: cambiar los documentos y regenerar.",
        "## Los edificios únicos no traen costo, vida ni tiempo de construcción en el",
        "## documento: su costo es provisional (promedio de los edificios de era con la",
        "## misma huella y era no mayor) y su vida y tiempo son provisionales. Están marcados con PROVISIONAL.",
        "",
        "static func register(buildings: Dictionary) -> void:",
        "\tfor entry: Dictionary in _ENTRIES:",
        '\t\tvar id: StringName = entry["id"]',
        "\t\tif buildings.has(id):",
        "\t\t\tcontinue",
        '\t\tvar footprint: int = entry["footprint"]',
        '\t\tvar cost: Dictionary = entry["cost"]',
        "\t\tif cost.is_empty():",
        '\t\t\tcost = {&"wood": 40 * footprint * footprint, &"stone": 20 * footprint * footprint}',
        '\t\tvar hp: int = entry["hp"] if entry["hp"] > 0 else 150 * footprint * footprint',
        "\t\tvar def := BuildingDef.new()",
        "\t\tdef.id = id",
        '\t\tdef.display_name = entry["name"]',
        '\t\tdef.civilization = entry["civ"]',
        "\t\tdef.footprint = footprint",
        "\t\tdef.cost = cost",
        "\t\tdef.hp = hp",
        "\t\tdef.build_ticks = 200 * footprint",
        "\t\tdef.radius_raw = 300 * footprint + 100",
        "\t\tdef.sight_raw = 7000",
        '\t\tdef.population_provided = entry["pop"]',
        '\t\tdef.drop_off_kinds = entry["drop"]',
        "\t\tbuildings[id] = def",
        "",
        "const _ENTRIES: Array = [",
    ]
    for x in entries:
        cost = "{" + ", ".join(f'&"{k}": {v}' for k, v in x["cost"].items()) + "}"
        drop = "[" + ", ".join(f'&"{d}"' for d in x["drop"]) + "]"
        tag = " # PROVISIONAL" if x["provisional"] else ""
        out.append(
            f'\t{{"id": &{gd_string(x["id"])}, "name": {gd_string(x["name"])}, '
            f'"civ": &{gd_string(x["civ"])}, "footprint": {x["footprint"]}, '
            f'"cost": {cost}, "hp": {x["hp"] or 0}, "drop": {drop}, "pop": {x["pop"]}}},{tag}'
        )
    out.append("]")
    OUT.write_text("\n".join(out) + "\n", encoding="utf-8")


def main():
    era = collect_era_buildings()
    seen = {x["id"] for x in era}
    unique = collect_unique_buildings(seen, era)
    entries = era + unique
    emit(entries)
    print(f"era: {len(era)}  civ: {len(unique)}  total: {len(entries)}  -> {OUT.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
