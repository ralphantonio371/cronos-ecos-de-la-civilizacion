# Genera game/scripts/data/building_catalog.gd desde docs/02 y docs/03.
# Uso: python3 tools/generar_catalogo_edificios.py  (requiere /home/claude/gen; ver nota en el commit)
import re, json, unicodedata, sys
ROOT = "/home/claude/cronos-ecos-de-la-civilizacion"
DOC2 = open(f"{ROOT}/docs/02_las_15_eras.md", encoding="utf-8").read().splitlines()
DOC3 = open(f"{ROOT}/docs/03_civilizaciones.md", encoding="utf-8").read().splitlines()

RES = {"C": "food", "M": "wood", "P": "stone", "O": "gold", "K": "knowledge",
       "Fe": "faith", "E": "energy", "Co": "fuel", "D": "data"}
DROP = {"comida": "food", "madera": "wood", "piedra": "stone", "oro": "gold",
        "pesca": "food", "conocimiento": "knowledge", "fe": "faith"}

def slug(text):
    t = unicodedata.normalize("NFKD", text).encode("ascii", "ignore").decode()
    t = re.sub(r"[^a-zA-Z0-9]+", "_", t.lower()).strip("_")
    return t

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
    kinds = []
    if "Almacena todos los recursos" in text:
        return ["food", "wood", "stone", "gold"]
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

def defaults(fp, hp, footprint_cost):
    return {
        "hp": hp if hp else 150 * fp * fp,
        "build_ticks": 200 * fp,
        "radius_raw": 300 * fp + 100,
    }

entries = []
seen = set()

# --- Edificios de era (docs/02): tablas "Edificio | Huella | Función | Costo"
era = 0
in_table = False
for line in DOC2:
    if line.startswith("## Era "):
        era = int(re.match(r"## Era (\d+)", line).group(1))
        in_table = False
        continue
    if line.startswith("| Edificio | Huella | Función | Costo"):
        in_table = True
        continue
    if in_table:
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
        fp = parse_footprint(huella)
        hp = parse_hp(funcion)
        entries.append({
            "id": bid, "name": name, "civ": "", "era": era, "footprint": fp,
            "cost": parse_cost(costo), "hp": hp, "drop": parse_drop(funcion),
            "pop": parse_pop(funcion), "function": funcion, "provisional": False,
        })

# --- Edificios únicos (docs/03): "- **Nombre** (NxN, era N): función"
CIVS = {"Egipcios": "egipcios", "Romanos": "romanos", "Griegos": "griegos", "Persas": "persas",
        "Cartagineses": "cartagineses", "Chinos": "chinos", "Indios": "indios", "Mayas": "mayas",
        "Aztecas": "aztecas", "Incas": "incas", "Mongoles": "mongoles", "Bizantinos": "bizantinos",
        "Vikingos": "vikingos", "Árabes / Califato": "arabes", "Otomanos": "otomanos",
        "Japoneses": "japoneses", "Coreanos": "coreanos", "Españoles": "espanoles",
        "Franceses": "franceses", "Británicos": "britanicos", "Alemanes": "alemanes",
        "Rusos": "rusos", "Estadounidenses": "estadounidenses", "Zulúes": "zulues"}
civ = None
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
    name, fp, _, era_n, funcion = m.group(1), int(m.group(2)), m.group(3), int(m.group(4)), m.group(5)
    bid = f"{civ}_{slug(name)}"
    if bid in seen:
        continue
    seen.add(bid)
    entries.append({
        "id": bid, "name": name, "civ": civ, "era": int(era_n), "footprint": fp,
        "cost": None, "hp": parse_hp(funcion), "drop": parse_drop(funcion),
        "pop": parse_pop(funcion), "function": funcion, "provisional": True,
    })

json.dump(entries, open("/home/claude/gen/entries.json", "w"), ensure_ascii=False, indent=1)
print("era:", sum(1 for e in entries if not e["civ"]), "civ:", sum(1 for e in entries if e["civ"]))

# --- Emitir GDScript (antes en emit.py) ---
e = json.load(open('/home/claude/gen/entries.json'))
def q(s): return '"' + s.replace('"', '\\"') + '"'
out = []
out.append('class_name BuildingCatalog\nextends RefCounted\n')
out.append('## Catálogo generado desde docs/02_las_15_eras.md (edificios de era) y')
out.append('## docs/03_civilizaciones.md (edificios únicos). No editar a mano: regenerar.')
out.append('## Los edificios únicos no traen costo, vida ni tiempo de construcción en el')
out.append('## documento: sus valores son provisionales y están marcados con PROVISIONAL.\n')
out.append('''
static func register(buildings: Dictionary) -> void:
	for entry: Dictionary in _ENTRIES:
		var id: StringName = entry["id"]
		if buildings.has(id):
			continue
		var footprint: int = entry["footprint"]
		var cost: Dictionary = entry["cost"]
		if cost.is_empty():
			cost = {&"wood": 40 * footprint * footprint, &"stone": 20 * footprint * footprint}
		var hp: int = entry["hp"] if entry["hp"] > 0 else 150 * footprint * footprint
		var def := BuildingDef.new()
		def.id = id
		def.display_name = entry["name"]
		def.civilization = entry["civ"]
		def.footprint = footprint
		def.cost = cost
		def.hp = hp
		def.build_ticks = 200 * footprint
		def.radius_raw = 300 * footprint + 100
		def.sight_raw = 7000
		def.population_provided = entry["pop"]
		def.drop_off_kinds = entry["drop"]
		buildings[id] = def
''')
out.append('const _ENTRIES: Array = [')
for x in e:
    cost = x['cost']
    cost_txt = '{' + ', '.join(f'&"{k}": {v}' for k, v in cost.items()) + '}' if cost else '{}'
    drop = '[' + ', '.join(f'&"{d}"' for d in x['drop']) + ']'
    hp = x['hp'] or 0
    tag = ' # PROVISIONAL' if x['provisional'] else ''
    out.append(f'\t{{"id": &{q(x["id"])}, "name": {q(x["name"])}, "civ": &{q(x["civ"])}, "footprint": {x["footprint"]}, "cost": {cost_txt}, "hp": {hp}, "drop": {drop}, "pop": {x["pop"]}}},{tag}')
out.append(']')
open('/home/claude/cronos-ecos-de-la-civilizacion/game/scripts/data/building_catalog.gd','w',encoding='utf-8').write('\n'.join(out)+'\n')
print('ok', len(e))
