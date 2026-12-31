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


# Edificio que entrena cada unidad de era. docs/02 no indica el edificio en todos
# los casos. Los marcados con "supuesto" son de tipo y era: las navales y aéreas
# están cerradas en docs/31 §6, y las terrestres se revisan aparte. Se cambian aquí.
UNIT_BUILDING = {
    # Era 1
    "cazador": "puesto_de_caza",
    "guerrero_de_lanza_de_silex": "taller_de_silex",  # supuesto
    "hendedor": "taller_de_silex",  # supuesto
    # Era 2
    "hondero": "centro_de_aldea",  # supuesto
    "guerrero_de_maza": "centro_de_aldea",  # supuesto
    "lancero_tribal": "centro_de_aldea",  # supuesto
    "canoa": "puerto_primitivo",
    # Era 3
    "lancero_de_bronce": "cuartel",
    "espadachin": "cuartel",
    "carro_de_guerra": "cuartel",  # supuesto
    "galera": "puerto",
    "mercader": "gremio_de_mercaderes",
    # Era 4
    "espadachin_de_hierro": "cuartel",
    "lancero_pesado": "cuartel",
    "arquero_compuesto": "cuartel",
    "caballeria_ligera": "establo",
    "ariete": "taller_de_asedio",
    "jefe_de_guerra": "cuartel",  # supuesto
    # Era 5
    "falangista": "cuartel",
    "legionario": "cuartel",
    "arquero_de_elite": "cuartel",  # supuesto
    "catafracto": "establo",
    "onagro": "taller_de_asedio",
    "trirreme": "carena",
    "elefante_de_guerra": "establo",  # supuesto
    # Era 6
    "caballero": "castillo",
    "sargento": "cuartel",
    "arquero_largo": "cuartel",  # supuesto
    "ballestero": "cuartel",  # supuesto
    "monje": "monasterio",
    "ariete_pesado": "taller_de_asedio",
    "dromon": "carena",  # buque de remos de guerra, como la trirreme (docs/02, Carena)
    # Era 7
    "caballero_pesado": "castillo",  # supuesto
    "ballestero_de_elite": "cuartel",  # supuesto
    "arcabucero_temprano": "cuartel",  # supuesto
    "bombarda": "fundicion_de_canones",
    "carraca": "puerto",  # galera de la línea de docs/02 (Puerto: entrena galeras)
    # Era 8
    "mosquetero": "cuartel",  # supuesto
    "piquero": "cuartel",  # supuesto
    "coracero": "establo",  # supuesto
    "artilleria_de_campana": "arsenal",
    "galeon": "puerto",  # galera de la línea de docs/02 (Puerto: entrena galeras)
    "ingeniero": "academia",  # supuesto
    # Era 9
    "fusilero_de_linea": "cuartel_moderno",
    "dragon": "cuartel_moderno",
    "canon_de_campana": "arsenal",  # supuesto
    "fragata": "puerto",  # galera de la línea de docs/02 (Puerto: entrena galeras)
    "oficial": "escuela_militar",
    "ingeniero_de_minas": "academia_de_ciencias",  # supuesto
    # Era 10
    "fusilero": "cuartel_industrial",  # supuesto
    "rifleman": "cuartel_industrial",  # supuesto
    "canon_de_retrocarga": "arsenal_industrial",
    "tren_blindado": "fabrica",  # supuesto
    "ironclad": "puerto",  # el puerto ya exige agua; el arsenal la exigiría a la artillería
    "ametralladora_gatling": "arsenal_industrial",
    # Era 11
    "infanteria_colonial": "cuartel_industrial",  # supuesto
    "caballeria_de_exploracion": "establo",  # supuesto
    "artilleria_de_sitio": "arsenal_industrial",  # supuesto
    "acorazado": "academia_naval",
    "ametralladora_pesada": "arsenal_industrial",  # supuesto
    "globo_de_observacion": "aerodromo",  # aeronave (docs/02, Aeródromo: entrena aviones)
    # Era 12
    "infanteria_de_trinchera": "cuartel_industrial",  # supuesto
    "ametralladora_de_escuadra": "arsenal_industrial",  # supuesto
    "tanque_ligero": "fabrica_de_tanques",
    "tanque_pesado": "fabrica_de_tanques",
    "caza": "aerodromo",
    "bombardero": "aerodromo",
    "submarino": "puerto_moderno",  # buque moderno (docs/02, Puerto moderno)
    "artilleria_de_largo_alcance": "arsenal_industrial",  # supuesto
    # Era 13
    "infanteria_motorizada": "cuartel_industrial",  # supuesto
    "tanque_principal": "fabrica_de_tanques",
    "helicoptero": "aerodromo",  # aeronave (docs/02, Aeródromo: entrena aviones)
    "caza_a_reaccion": "aerodromo",  # aeronave (docs/02, Aeródromo: entrena aviones)
    "bombardero_estrategico": "base_aerea_moderna",  # aviación avanzada (docs/02, Base aérea moderna)
    "submarino_nuclear": "puerto_moderno",  # buque moderno (docs/02, Puerto moderno)
    "misil_tactico": "base_de_misiles",
    # Era 14
    "infanteria_mecanizada": "cuartel_industrial",  # supuesto
    "vehiculo_blindado": "fabrica_automatizada",  # supuesto
    "dron_de_reconocimiento": "fabrica_automatizada",  # supuesto
    "caza_furtivo": "base_aerea_moderna",  # aviación avanzada (docs/02, Base aérea moderna)
    "misil_de_crucero": "base_de_misiles",  # supuesto
    "fragata_moderna": "puerto_moderno",  # buque moderno (docs/02, Puerto moderno)
    # Era 15
    "infanteria_de_elite": "cuartel_industrial",  # supuesto
    "dron_armado": "fabrica_de_drones",
    "caza_de_sexta_generacion": "base_aerea_moderna",  # aviación avanzada (docs/02, Base aérea moderna)
    "sistema_antiaereo": "arsenal_industrial",  # artillería antiaérea (docs/02, Arsenal industrial)
    "vehiculo_autonomo": "fabrica_automatizada",  # supuesto
    "operador_ciber": "centro_de_ciberseguridad_avanzado",  # supuesto
}

# Unidades del diseño que ya existen en el juego (o son aldeanos y exploradores,
# que ya están cubiertos): no se crean de nuevo.
# Edificios defensivos que disparan (docs/02): ataque, alcance y visión por regla (docs/31 §7).
DEFENSIVE_BUILDINGS = {
    "torre_de_vigilancia", "torre_de_arqueros", "torre_del_homenaje", "castillo", "bastion",
    "fuerte_de_tierra", "fuerte_de_hormigon", "bunker", "muralla_con_torres",
}

UNIT_ALREADY_IN_GAME = {"recolector", "aldeano", "pastor", "explorador", "arquero"}

# Arquetipos de combate: valores de partida por categoría (mismos que _make_civ_unit).
ARCHETYPES = {
    "arquero": {"cost": {"wood": 45, "gold": 15}, "build_ticks": 300, "hp": 60, "speed_raw": 2400,
                "attack": 8, "armor": 0, "attack_range_raw": 4800, "attack_cooldown_ticks": 38,
                "projectile_speed_raw": 9000, "sight_raw": 7500},
    "caballeria": {"cost": {"food": 80, "gold": 30}, "build_ticks": 340, "hp": 120, "speed_raw": 3200,
                   "attack": 12, "armor": 1, "attack_range_raw": 900, "attack_cooldown_ticks": 30,
                   "projectile_speed_raw": 0, "sight_raw": 8000},
    "asedio": {"cost": {"wood": 120, "gold": 60}, "build_ticks": 420, "hp": 150, "speed_raw": 1600,
               "attack": 25, "armor": 0, "attack_range_raw": 3500, "attack_cooldown_ticks": 60,
               "projectile_speed_raw": 7000, "sight_raw": 6000},
    "civil": {"cost": {"food": 50}, "build_ticks": 240, "hp": 40, "speed_raw": 2600,
              "attack": 3, "armor": 0, "attack_range_raw": 800, "attack_cooldown_ticks": 40,
              "projectile_speed_raw": 0, "sight_raw": 6000},
    "infanteria": {"cost": {"food": 60, "wood": 20}, "build_ticks": 280, "hp": 100, "speed_raw": 2500,
                   "attack": 10, "armor": 2, "attack_range_raw": 950, "attack_cooldown_ticks": 30,
                   "projectile_speed_raw": 0, "sight_raw": 6500},
}


## Dominio de cada arquetipo: tierra, naval (solo agua) o aereo (vuela).
## Naval y aéreo son categorías propias; el dominio sale de ellas (ver domain_for).
ARCHETYPES["naval"] = {"cost": {"wood": 120, "gold": 40}, "build_ticks": 420, "hp": 260,
                       "speed_raw": 2000, "attack": 12, "armor": 3, "attack_range_raw": 4000,
                       "attack_cooldown_ticks": 45, "projectile_speed_raw": 7000, "sight_raw": 8000}
ARCHETYPES["aereo"] = {"cost": {"wood": 100, "gold": 60, "fuel": 12}, "build_ticks": 480, "hp": 150,
                       "speed_raw": 4000, "attack": 14, "armor": 0, "attack_range_raw": 1500,
                       "attack_cooldown_ticks": 35, "projectile_speed_raw": 0, "sight_raw": 9000}

# Tabla de bonus de cada categoría naval o aérea (porcentaje de daño; -100 bloquea).
# Extracto de docs/04 §2.1. Las categorías terrestres no declaran nada contra
# aéreos ni navales, y eso ya les impide golpearlos.
# Decisiones de docs/31 §5: docs/04 no tiene columna naval. Contra un naval, la fila
# naval da 0 (sin bonus), porque su celda de vehículo (0,0) bloquearía todo combate
# naval, y docs/02 presenta a los navales como buques de guerra. Aéreos y antiaéreos
# usan la columna Vehículo de sus filas (1,6 y 0,7) para los navales.
COMBAT_ROWS = {
    "naval": {"naval": 0, "edificio": -40, "infanteria": -100, "arquero": -100,
              "caballeria": -100, "asedio": -100, "aereo": -100},
    "aereo": {"infanteria": 60, "arquero": 40, "caballeria": 50, "asedio": 80,
              "edificio": 50, "naval": 60, "aereo": 0},
}
# Fila «Artillería antiaérea» del diseño: la usan los antiaéreos terrestres y el búnker.
ANTI_AIR_ROW = {"infanteria": -40, "arquero": -50, "caballeria": -60, "asedio": -50,
                "edificio": -20, "naval": -30, "aereo": 200}
# Edificios que disparan a aéreos (docs/04: el búnker es antiaéreo y terrestre).
AIR_DEFENSE_BUILDINGS = {"bunker"}

# Transporte: plazas por unidad. docs/02 solo da la cifra de la canoa (4); el resto
# son reglas de este generador: carraca «transporte y combate» 6, galeón «transporte
# pesado» 8, helicóptero «transporte» 4 (docs/31 §6).
TRANSPORT_CAPACITY = {"canoa": 4, "carraca": 6, "galeon": 8, "helicoptero": 4}
# Combustible (docs/31 §9): costo base de un vehículo blindado y consumo por periodo
# de 200 ticks. Las aeronaves consumen FUEL_UPKEEP_AIR y los vehículos, FUEL_UPKEEP_VEHICLE.
VEHICLE_FUEL_COST = 6
FUEL_UPKEEP_AIR = 2
FUEL_UPKEEP_VEHICLE = 1
# Puntos de entrega de los edificios de recurso nuevos: el carbón va a la central
# y el petróleo a la refinería (docs/02, era 9 y era 12).
DROP_OVERRIDES = {"central_de_carbon": ["coal"], "refineria": ["oil"]}


def is_anti_air(name, notes):
    text = (name + " " + notes).lower()
    return "antiaér" in text or "antiaereo" in text


def domain_for(archetype):
    return {"naval": "naval", "aereo": "aereo"}.get(archetype, "tierra")


def combat_table(archetype, anti_air):
    """Tabla de bonus de una unidad: la de su categoría, o la antiaérea si lo es."""
    if anti_air:
        if archetype == "asedio":
            return dict(ANTI_AIR_ROW)
        # Un naval antiaéreo (fragata moderna) conserva su fila y suma la ventaja aérea.
        table = dict(COMBAT_ROWS.get(archetype, {}))
        table["aereo"] = ANTI_AIR_ROW["aereo"]
        return table
    return dict(COMBAT_ROWS.get(archetype, {}))


def archetype_for(unit_type):
    """Categoría de combate según el tipo de la tabla del diseño."""
    t = unit_type.lower()
    if t == "naval":
        return "naval"
    if t.startswith("aéreo") or t.startswith("aereo"):
        return "aereo"
    if t.startswith("arquero"):
        return "arquero"
    if t.startswith("caballería"):
        return "caballeria"
    if t.startswith(("asedio", "misil", "artillería")):
        return "asedio"
    if t in ("economía", "soporte"):
        return "civil"
    return "infanteria"


def era_scaled(stats, era):
    """Escala de partida por era: costo +20 % por era desde la 2, vida +10 %, ataque +1 cada 3 eras."""
    factor = 1 + 0.2 * (era - 1)
    out = dict(stats)
    out["cost"] = {k: max(5, int(round(v * factor / 5.0)) * 5) for k, v in stats["cost"].items()}
    out["hp"] = int(round(stats["hp"] * (1 + 0.1 * (era - 1))))
    out["attack"] = stats["attack"] + (era - 1) // 3
    return out


def collect_era_units():  # noqa: D103
    units, era, mode = [], 0, None
    for line in DOC2:
        m = re.match(r"## Era (\d+)", line)
        if m:
            era = int(m.group(1))
            mode = None
            continue
        if line.startswith("### Unidades nuevas"):
            mode = "u"
            continue
        if line.startswith("### "):
            mode = None
        if mode != "u" or not line.startswith("|"):
            continue
        cells = [c.strip() for c in line.strip().strip("|").split("|")]
        if len(cells) < 2 or cells[0] in ("Unidad",) or set(cells[0]) <= {"-", " "}:
            continue
        uid = slug(cells[0])
        if not uid or uid in UNIT_ALREADY_IN_GAME or any(u["id"] == uid for u in units):
            continue
        notes = cells[2] if len(cells) > 2 else ""
        archetype = archetype_for(cells[1])
        units.append({"id": uid, "name": cells[0], "type": cells[1], "era": era,
                      "archetype": archetype, "notes": notes,
                      "anti_air": is_anti_air(cells[0], notes),
                      "no_attack": "sin ataque" in notes.lower(),
                      "vehicle": cells[1].lower().startswith("vehículo")})
    return units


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
            "cost": parse_cost(costo), "hp": parse_hp(funcion),
            "drop": DROP_OVERRIDES.get(bid, parse_drop(funcion)), "pop": parse_pop(funcion),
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
            "id": bid, "name": name, "civ": civ, "era": era_n, "footprint": fp,
            "cost": provisional_cost(fp, era_n, era_buildings),
            "hp": parse_hp(funcion), "drop": parse_drop(funcion),
            "pop": parse_pop(funcion),
        })
    return entries


def gd_string(s):
    return '"' + s.replace('"', '\\"') + '"'


UNIT_OUT = ROOT / "game" / "scripts" / "data" / "unit_catalog.gd"


# Nombres en inglés de las unidades del diseño (las claves en español salen del diseño).
UNIT_NAME_EN = {
    "cazador": "Hunter", "guerrero_de_lanza_de_silex": "Flint-spear warrior", "hendedor": "Cleaver",
    "hondero": "Slinger", "guerrero_de_maza": "Mace warrior", "lancero_tribal": "Tribal spearman",
    "canoa": "Canoe", "lancero_de_bronce": "Bronze spearman", "espadachin": "Swordsman",
    "carro_de_guerra": "War chariot", "galera": "Galley", "mercader": "Merchant",
    "espadachin_de_hierro": "Iron swordsman", "lancero_pesado": "Heavy spearman",
    "arquero_compuesto": "Composite archer", "caballeria_ligera": "Light cavalry",
    "ariete": "Battering ram", "jefe_de_guerra": "War chief", "falangista": "Phalangite",
    "legionario": "Legionary", "arquero_de_elite": "Elite archer", "catafracto": "Cataphract",
    "onagro": "Onager", "trirreme": "Trireme", "elefante_de_guerra": "War elephant",
    "caballero": "Knight", "sargento": "Sergeant", "arquero_largo": "Longbowman",
    "ballestero": "Crossbowman", "monje": "Monk", "ariete_pesado": "Heavy ram", "dromon": "Dromon",
    "caballero_pesado": "Heavy knight", "ballestero_de_elite": "Elite crossbowman",
    "arcabucero_temprano": "Early arquebusier", "bombarda": "Bombard", "carraca": "Carrack",
    "mosquetero": "Musketeer", "piquero": "Pikeman", "coracero": "Cuirassier",
    "artilleria_de_campana": "Field artillery", "galeon": "Galleon", "ingeniero": "Engineer",
    "fusilero_de_linea": "Line rifleman", "dragon": "Dragoon", "canon_de_campana": "Field cannon",
    "fragata": "Frigate", "oficial": "Officer", "ingeniero_de_minas": "Mine engineer",
    "fusilero": "Rifleman", "rifleman": "Sharpshooter", "canon_de_retrocarga": "Breech-loading cannon",
    "tren_blindado": "Armored train", "ironclad": "Ironclad", "ametralladora_gatling": "Gatling gun",
    "infanteria_colonial": "Colonial infantry", "caballeria_de_exploracion": "Scout cavalry",
    "artilleria_de_sitio": "Siege artillery", "acorazado": "Battleship",
    "ametralladora_pesada": "Heavy machine gun", "globo_de_observacion": "Observation balloon",
    "infanteria_de_trinchera": "Trench infantry", "ametralladora_de_escuadra": "Squad machine gun",
    "tanque_ligero": "Light tank", "tanque_pesado": "Heavy tank", "caza": "Fighter",
    "bombardero": "Bomber", "submarino": "Submarine", "artilleria_de_largo_alcance": "Long-range artillery",
    "infanteria_motorizada": "Motorized infantry", "tanque_principal": "Main battle tank",
    "helicoptero": "Helicopter", "caza_a_reaccion": "Jet fighter",
    "bombardero_estrategico": "Strategic bomber", "submarino_nuclear": "Nuclear submarine",
    "misil_tactico": "Tactical missile", "infanteria_mecanizada": "Mechanized infantry",
    "vehiculo_blindado": "Armored vehicle", "dron_de_reconocimiento": "Reconnaissance drone",
    "caza_furtivo": "Stealth fighter", "misil_de_crucero": "Cruise missile",
    "fragata_moderna": "Modern frigate", "infanteria_de_elite": "Elite infantry",
    "dron_armado": "Armed drone", "caza_de_sexta_generacion": "Sixth-generation fighter",
    "sistema_antiaereo": "Anti-aircraft system", "vehiculo_autonomo": "Autonomous vehicle",
    "operador_ciber": "Cyber operator",
}

LOCALE_PATH = ROOT / "game" / "scripts" / "core" / "locale.gd"
LOCALE_BEGIN = "\t\t# BEGIN unidades del diseño (generado)"
LOCALE_END = "\t\t# END unidades del diseño (generado)"


def locale_rows(units, lang):
    rows = []
    for u in units:
        value = u["name"] if lang == "es" else UNIT_NAME_EN[u["id"]]
        rows.append(f'\t\t&{gd_string("data.unit." + u["id"])}: {gd_string(value)},')
    return rows


def write_locale(units):
    """Reescribe los dos bloques generados (ES y EN) de nombres de unidad en locale.gd."""
    text = LOCALE_PATH.read_text(encoding="utf-8")
    missing = [u["id"] for u in units if u["id"] not in UNIT_NAME_EN]
    if missing:
        raise SystemExit("faltan nombres en inglés: " + ", ".join(missing))
    out, pos, index = [], 0, 0
    langs = ["es", "en"]
    while True:
        begin = text.find(LOCALE_BEGIN, pos)
        if begin < 0:
            out.append(text[pos:])
            break
        if index >= len(langs):
            raise SystemExit("locale.gd tiene más de dos bloques generados")
        end = text.index(LOCALE_END, begin)
        out.append(text[pos:begin])
        out.append(LOCALE_BEGIN + "\n" + "\n".join(locale_rows(units, langs[index])) + "\n")
        pos = end
        index += 1
    if index != 2:
        raise SystemExit("locale.gd debe tener dos bloques generados de unidades")
    LOCALE_PATH.write_text("".join(out), encoding="utf-8")


def defense_stats(era_n, bid):
    """Valores de partida de un edificio defensivo: ataque 3 + era, alcance de 5 celdas + 1 cada 3 eras."""
    if bid not in DEFENSIVE_BUILDINGS:
        return {"attack": 0, "range": 0, "cooldown": 40, "sight": 7000}
    sight = 8000 if bid.startswith("torre") else 7000
    return {"attack": 3 + era_n, "range": (5 + era_n // 3) * 1000, "cooldown": 40, "sight": sight}


def gd_dict(d):
    return "{" + ", ".join(f'&"{k}": {v}' for k, v in d.items()) + "}"


def emit_buildings(entries, trains_by_building):
    out = [
        "class_name BuildingCatalog",
        "extends RefCounted",
        "",
        "## Catálogo generado por tools/generar_catalogo_edificios.py desde",
        "## docs/02_las_15_eras.md (edificios de era) y docs/03_civilizaciones.md",
        "## (edificios únicos). No editar a mano: cambiar los documentos y regenerar.",
        "## Costo, vida y tiempo de los edificios únicos salen de la regla fija de docs/31 §7.",
        "## Las unidades que entrena cada edificio vienen de UNIT_BUILDING en el generador.",
        "",
        "static func register(buildings: Dictionary) -> void:",
        "\tfor entry: Dictionary in _ENTRIES:",
        '\t\tvar id: StringName = entry["id"]',
        "\t\tif buildings.has(id):",
        "\t\t\tif entry[\"civ\"] != &\"\":",
        "\t\t\t\tbuildings[id].era = entry[\"era\"]",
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
        '\t\tdef.sight_raw = entry["sight"]',
        '\t\tdef.attack = entry["attack"]',
        '\t\tdef.attack_range_raw = entry["range"]',
        '\t\tdef.attack_cooldown_ticks = entry["cooldown"]',
        '\t\tdef.population_provided = entry["pop"]',
        '\t\tdef.drop_off_kinds = entry["drop"]',
        "\t\tdef.trains = entry[\"trains\"].duplicate()",
        "\t\tdef.era = entry[\"era\"]",
        '\t\tdef.bonus_vs = entry["bonus_vs"].duplicate()',
        '\t\tdef.requires_water = entry["water"]',
        "\t\tbuildings[id] = def",
        "",
        "const _ENTRIES: Array = [",
    ]
    for x in entries:
        cost = gd_dict(x["cost"])
        drop = "[" + ", ".join(f'&"{d}"' for d in x["drop"]) + "]"
        trains = "[" + ", ".join(f'&"{u}"' for u in trains_by_building.get(x["id"], [])) + "]"
        d = defense_stats(x["era"], x["id"])
        out.append(
            f'\t{{"id": &{gd_string(x["id"])}, "name": {gd_string(x["name"])}, '
            f'"civ": &{gd_string(x["civ"])}, "footprint": {x["footprint"]}, '
            f'"cost": {cost}, "hp": {x["hp"] or 0}, "drop": {drop}, "pop": {x["pop"]}, '
            f'"era": {x["era"]}, "trains": {trains}, "attack": {d["attack"]}, '
            f'"range": {d["range"]}, "cooldown": {d["cooldown"]}, "sight": {d["sight"]}, '
            f'"water": {"true" if x["water"] else "false"}, "bonus_vs": {gd_dict(x["bonus"])}}},'
        )
    out.append("]")
    OUT.write_text("\n".join(out) + "\n", encoding="utf-8")


def emit_units(units):
    out = [
        "class_name UnitCatalog",
        "extends RefCounted",
        "",
        "## Catálogo generado por tools/generar_catalogo_edificios.py desde la tabla",
        "## «Unidades nuevas» de cada era en docs/02_las_15_eras.md. Las estadísticas son",
        "## de partida: categoría de combate + escala por era. No editar a mano.",
        "",
        "static func register(units: Dictionary) -> void:",
        "\tfor entry: Dictionary in _ENTRIES:",
        '\t\tvar id: StringName = entry["id"]',
        "\t\tif units.has(id):",
        "\t\t\tcontinue",
        "\t\tvar def := UnitDef.new()",
        "\t\tdef.id = id",
        '\t\tdef.display_name = entry["name"]',
        '\t\tdef.category = entry["category"]',
        '\t\tdef.cost = entry["cost"].duplicate()',
        '\t\tdef.build_ticks = entry["build_ticks"]',
        '\t\tdef.hp = entry["hp"]',
        '\t\tdef.speed_raw = entry["speed_raw"]',
        '\t\tdef.attack = entry["attack"]',
        '\t\tdef.armor = entry["armor"]',
        '\t\tdef.attack_range_raw = entry["attack_range_raw"]',
        '\t\tdef.attack_cooldown_ticks = entry["attack_cooldown_ticks"]',
        '\t\tdef.projectile_speed_raw = entry["projectile_speed_raw"]',
        '\t\tdef.sight_raw = entry["sight_raw"]',
        '\t\tdef.domain = entry["domain"]',
        '\t\tdef.era = entry["era"]',
        '\t\tdef.bonus_vs = entry["bonus_vs"].duplicate()',
        '\t\tdef.capacity = entry["capacity"]',
        '\t\tdef.fuel_upkeep = entry["fuel_upkeep"]',
        "\t\tdef.population_cost = 1",
        "\t\tdef.radius_raw = 300",
        "\t\tunits[id] = def",
        "",
        "const _ENTRIES: Array = [",
    ]
    for u in units:
        st = u["stats"]
        out.append(
            f'\t{{"id": &{gd_string(u["id"])}, "name": {gd_string(u["name"])}, '
            f'"category": &{gd_string(u["archetype"])}, "era": {u["era"]}, '
            f'"cost": {gd_dict(st["cost"])}, "build_ticks": {st["build_ticks"]}, "hp": {st["hp"]}, '
            f'"speed_raw": {st["speed_raw"]}, "attack": {st["attack"]}, "armor": {st["armor"]}, '
            f'"attack_range_raw": {st["attack_range_raw"]}, '
            f'"attack_cooldown_ticks": {st["attack_cooldown_ticks"]}, '
            f'"projectile_speed_raw": {st["projectile_speed_raw"]}, "sight_raw": {st["sight_raw"]}, '
            f'"domain": &{gd_string(u["domain"])}, "bonus_vs": {gd_dict(u["bonus"])}, '
            f'"capacity": {u["capacity"]}, "fuel_upkeep": {u["fuel_upkeep"]}}},'
        )
    out.append("]")
    UNIT_OUT.write_text("\n".join(out) + "\n", encoding="utf-8")


def main():
    era_b = collect_era_buildings()
    seen = {x["id"] for x in era_b}
    unique = collect_unique_buildings(seen, era_b)
    entries = era_b + unique

    units = collect_era_units()
    for u in units:
        base = dict(ARCHETYPES[u["archetype"]])
        base["cost"] = dict(base["cost"])
        if u["vehicle"]:
            base["cost"]["fuel"] = VEHICLE_FUEL_COST
        u["stats"] = era_scaled(base, u["era"])
        if u["no_attack"]:
            # Transporte o reconocimiento: sin arma, pero conserva cuerpo y visión.
            u["stats"]["attack"] = 0
        u["domain"] = domain_for(u["archetype"])
        u["bonus"] = combat_table(u["archetype"], u["anti_air"])
        u["capacity"] = TRANSPORT_CAPACITY.get(u["id"], 0)
        if u["archetype"] == "aereo":
            u["fuel_upkeep"] = FUEL_UPKEEP_AIR
        elif u["vehicle"]:
            u["fuel_upkeep"] = FUEL_UPKEEP_VEHICLE
        else:
            u["fuel_upkeep"] = 0
    unit_ids = {u["id"] for u in units}
    building_ids = {b["id"] for b in entries}

    errors = []
    for uid, bid in UNIT_BUILDING.items():
        if uid not in unit_ids:
            errors.append(f"unidad sin definir en el diseño: {uid}")
        if bid not in building_ids:
            errors.append(f"edificio de {uid} no existe: {bid}")
    for u in units:
        if u["id"] not in UNIT_BUILDING:
            errors.append(f"unidad sin edificio asignado: {u['id']}")
    if errors:
        raise SystemExit("\n".join(errors))

    trains = {}
    for uid, bid in UNIT_BUILDING.items():
        trains.setdefault(bid, []).append(uid)
    # Un edificio que entrena navales debe tocar el agua (BuildCommand lo exige).
    naval_ids = {u["id"] for u in units if u["domain"] == "naval"}
    for x in entries:
        x["water"] = any(uid in naval_ids for uid in trains.get(x["id"], []))
        x["bonus"] = dict(ANTI_AIR_ROW) if x["id"] in AIR_DEFENSE_BUILDINGS else {}

    emit_units(units)
    emit_buildings(entries, trains)
    write_locale(units)
    print(f"edificios: {len(entries)} (era {len(era_b)}, únicos {len(unique)}); "
          f"unidades: {len(units)}; edificios que entrenan: {len(trains)}")


if __name__ == "__main__":
    main()
