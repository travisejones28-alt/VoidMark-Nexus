"""Build Data/SpawnsLearned.lua from herb and ore spots Nexus learned while you gathered.

Usage (from the repo folder, any account's saved file, as many as you like):
  python tools/bake_learned_spots.py "C:\\Program Files (x86)\\World of Warcraft\\_forever_\\WTF\\Account\\ACCOUNT\\SavedVariables\\VoidMarkNexus.lua" [more files...]

Learned spots are merged into tools/data/learned_spots.txt (kept between runs, so nothing is lost
when the game trims its own list), then Data/SpawnsLearned.lua is rebuilt from that file. A spot is
shipped only when no spawn of the same node (any object ID with that name) in Data/Spawns*.lua,
or one already shipped, is within 0.5% of the map. Spots GatherMateExtras lists as off the Forever
map are never shipped. With no arguments, only rebuilds from tools/data/learned_spots.txt.
"""
from pathlib import Path
import re
import sys

root = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(root / 'tools'))
import bake_gathermate_herbs as gm  # noqa: E402

STORE = root / 'tools/data/learned_spots.txt'
OUT = root / 'Data/SpawnsLearned.lua'
EXISTING = ['Spawns.lua', 'SpawnsExtra.lua', 'SpawnsOre.lua', 'SpawnsHerb.lua', 'SpawnsGatherMate.lua']
RADIUS2 = 0.005 ** 2

TOKEN = re.compile(r'\s*(?:--\[\[.*?\]\]|--[^\n]*\n?)*\s*('
                   r'"(?:\\.|[^"\\])*"|\[|\]|\{|\}|=|,|;|true\b|false\b|nil\b|'
                   r'-?(?:0x[0-9a-fA-F]+|\d+\.?\d*(?:[eE][-+]?\d+)?|\.\d+(?:[eE][-+]?\d+)?)|[A-Za-z_]\w*)', re.S)

def lua_value(text, pos):
    """Parse one Lua value (SavedVariables subset) at pos; return (value, newpos)."""
    m = TOKEN.match(text, pos); assert m, text[pos:pos + 60]; t = m.group(1); pos = m.end()
    if t == '{':
        d, n = {}, 1
        while True:
            m = TOKEN.match(text, pos); assert m, text[pos:pos + 60]
            if m.group(1) == '}': return d, m.end()
            if m.group(1) in (',', ';'): pos = m.end(); continue
            if m.group(1) == '[':
                key, pos = lua_value(text, m.end())
                m = TOKEN.match(text, pos); assert m.group(1) == ']'; pos = m.end()
                m = TOKEN.match(text, pos); assert m.group(1) == '='; pos = m.end()
                d[key], pos = lua_value(text, pos)
            else:
                m2 = TOKEN.match(text, m.end())
                if re.match(r'[A-Za-z_]', m.group(1)) and m2 and m2.group(1) == '=' and m.group(1) not in ('true', 'false', 'nil'):
                    d[m.group(1)], pos = lua_value(text, m2.end())
                else:
                    d[n], pos = lua_value(text, pos); n += 1
    if t.startswith('"'):
        return bytes(t[1:-1], 'utf-8').decode('unicode_escape', 'ignore'), pos
    if t == 'true': return True, pos
    if t == 'false': return False, pos
    if t == 'nil': return None, pos
    try: return (int(t, 0) if re.fullmatch(r'-?(0x[0-9a-fA-F]+|\d+)', t) else float(t)), pos
    except ValueError: raise ValueError(f'unexpected {t!r}')

def read_saved(path):
    text = Path(path).read_text(encoding='utf-8', errors='replace')
    m = re.search(r'^VoidMarkNexusDB\s*=\s*', text, re.M)
    if not m: raise SystemExit(f'{path}: no VoidMarkNexusDB in this file')
    db, _ = lua_value(text, m.end())
    out = []
    for map_id, nodes in (db.get('nodes') or {}).items():
        if not isinstance(map_id, int) or not isinstance(nodes, dict): continue
        for p in nodes.values():
            if not isinstance(p, dict): continue
            o, x, y = p.get('object'), p.get('x'), p.get('y')
            if isinstance(o, (int, float)) and isinstance(x, (int, float)) and isinstance(y, (int, float)) and 0 < x < 1 and 0 < y < 1:
                out.append((int(o), map_id, round(float(x), 4), round(float(y), 4)))
    return out

def load_store():
    pts = set()
    if STORE.exists():
        for line in STORE.read_text().splitlines():
            if line and not line.startswith('#'):
                o, m, x, y = line.split()
                pts.add((int(o), int(m), float(x), float(y)))
    return pts

def existing_spots(nodes):
    seen = {}
    for f in EXISTING:
        t = gm.strip_comments((root / 'Data' / f).read_text())
        anchor = t.index('spawns =') if 'addon.spawns' in t else t.index('local extra')
        for oid, zones in gm.lua_table(t, t.index('{', anchor)).items():
            if oid not in nodes: continue
            for m, pts in zones.items():
                seen.setdefault((nodes[oid][1], m), []).extend(zip(pts[0::2], pts[1::2]))
    et = (root / 'tools/data/gathermate' / gm.EXTRAS).read_text()
    moved = {}
    for m, c, g in gm.extras_block(et, 'ns.MOVED'):
        x, y = gm.unpack(c); moved.setdefault((gm.GM2_HERBS[g], m), []).append((x, y))
    for key, bad in moved.items():
        seen[key] = [(a, b) for a, b in seen.get(key, []) if all((a - x) ** 2 + (b - y) ** 2 >= gm.MOVED_RADIUS2 for x, y in bad)]
    return seen, moved

def main(paths):
    nodes = gm.node_names()
    store = load_store(); before = len(store)
    for p in paths:
        got = [s for s in read_saved(p) if s[0] in nodes]
        print(f'{p}: {len(got)} learned herb/ore spots'); store |= set(got)
    STORE.parent.mkdir(parents=True, exist_ok=True)
    STORE.write_text('# object map x y — learned by Nexus in game (tools/bake_learned_spots.py)\n' +
                     ''.join(f'{o} {m} {x:g} {y:g}\n' for o, m, x, y in sorted(store)))
    seen, moved = existing_spots(nodes)
    ship = {}
    for o, m, x, y in sorted(store):
        name = nodes[o][1]
        if any((a - x) ** 2 + (b - y) ** 2 < gm.MOVED_RADIUS2 for a, b in moved.get((name, m), [])): continue
        near = seen.setdefault((name, m), [])
        if any((a - x) ** 2 + (b - y) ** 2 < RADIUS2 for a, b in near): continue
        near.append((x, y)); ship.setdefault(o, {}).setdefault(m, []).extend((x, y))
    total = sum(len(p) // 2 for z in ship.values() for p in z.values())
    out = ['-- Herb and ore spots learned in game by Nexus that its spawn list was missing (generated by',
           '-- tools/bake_learned_spots.py from tools/data/learned_spots.txt; do not edit).',
           f'-- {total} spots, each kept only when no spawn of the same node was within 0.5% of the map.',
           'local _, N = ...', 'local extra = {']
    for o in sorted(ship):
        out.append(f' -- {nodes[o][1]}'); out.append(f' [{o}]={{')
        for m in sorted(ship[o]): out.append(f'  [{m}]={{' + ','.join(f'{v:g}' for v in ship[o][m]) + '},')
        out.append(' },')
    out += ['}', 'N.spawns = N.spawns or {}', 'local count = 0',
            'for object, zones in pairs(extra) do',
            ' N.spawns[object] = N.spawns[object] or {}',
            ' for map, pts in pairs(zones) do',
            '  local list = N.spawns[object][map] or {}',
            '  N.spawns[object][map] = list',
            '  for i = 1, #pts do list[#list+1] = pts[i] end',
            '  count = count + #pts / 2',
            ' end',
            'end',
            'N.extraLearnedSpots = count', '']
    OUT.write_text('\n'.join(out))
    print(f'learned store: {len(store)} spots ({len(store) - before} new); SpawnsLearned.lua: {total} shipped')

if __name__ == '__main__':
    main(sys.argv[1:])
