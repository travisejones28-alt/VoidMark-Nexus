"""Build Data/SpawnsGatherMate.lua: Forever herb spots from GatherMate data that Nexus lacks.

Inputs (tools/data/gathermate/), in priority order:
  1. GatherMateExtras 1.12.1 Nodes.lua: ns.SPAWNS herb spots fitted to the Forever map, and ns.MOVED,
     Wowhead points that sit off the Forever map (Eastern Plaguelands drawn too large, Redridge shifted).
  2. Forever HerbalismData.lua from GatherMate2_Data v43.0.
  3. Forever HerbalismData.lua from GatherMate2_Data Wowhead Classic 2026-12-10.
  4. CraftedGather 0.2.38 Forever Data/Predefined.lua (from GatherLite 8.2.0, MIT, Copyright (c) 2019 Wuild).
GatherMate packs a spot as x*1e4*1e6 + y*1e4*100. Moved points (and any spot within 0.15% of one) are never added, and the matching
spots already in Data/Spawns*.lua (within 0.15% of the map, same herb) are removed at load.
A spot is kept only when no spawn of the same herb (any object ID with that name) already in
Data/Spawns*.lua, or already kept from these inputs, is within 0.5% of the map. Re-run after
updating an input or any Data/Spawns*.lua file this reads.
"""
from pathlib import Path
import re

root = Path(__file__).resolve().parents[1]
EXTRAS = 'gathermateextras_1.12.1_nodes.lua'
MOVED_RADIUS2 = 0.0015 ** 2
CRAFTED = 'craftedgather_0.2.38_forever_predefined.lua'
INPUTS = ['gm2data_v43_forever_herbs.lua', 'gm2data_wowhead_classic_2026-12-10_forever_herbs.lua']
EXISTING = ['Spawns.lua', 'SpawnsExtra.lua', 'SpawnsHerb.lua']
RADIUS2 = 0.005 ** 2
GM2_HERBS = {401: 'Peacebloom', 402: 'Silverleaf', 403: 'Earthroot', 404: 'Mageroyal', 405: 'Briarthorn',
    407: 'Stranglekelp', 408: 'Bruiseweed', 409: 'Wild Steelbloom', 410: 'Grave Moss', 411: 'Kingsblood',
    412: 'Liferoot', 413: 'Fadeleaf', 414: 'Goldthorn', 415: "Khadgar's Whisker", 416: 'Wintersbite',
    417: 'Firebloom', 418: 'Purple Lotus', 420: "Arthas' Tears", 421: 'Sungrass', 422: 'Blindweed',
    423: 'Ghost Mushroom', 424: 'Gromsblood', 425: 'Golden Sansam', 426: 'Dreamfoil',
    427: 'Mountain Silversage', 428: 'Plaguebloom', 429: 'Icecap', 431: 'Black Lotus',
    4401: 'Demonsage', 4402: 'Marefoil'}

def lua_table(text, start):
    """Parse the Lua table literal at text[start] ('{') holding [int]=table / numbers."""
    tok = re.compile(r'\s*(\[\s*(\d+)\s*\]\s*=|\{|\}|-?\d*\.?\d+(?:e-?\d+)?|,)')
    pos = start
    def parse():
        nonlocal pos
        m = tok.match(text, pos); assert m and m.group(1) == '{', text[pos:pos+40]; pos = m.end()
        d, lst = {}, []
        while True:
            m = tok.match(text, pos); assert m, text[pos:pos+40]; t = m.group(1); pos = m.end()
            if t == '}': return d if d else lst
            if t == ',': continue
            if m.group(2):
                key = int(m.group(2))
                m2 = tok.match(text, pos)
                if m2.group(1) == '{': d[key] = parse()
                else: pos = m2.end(); d[key] = float(m2.group(1))
            else: lst.append(float(t))
    return parse()

def strip_comments(t): return re.sub(r'--[^\n]*', '', t)

def node_names():
    t = (root / 'Data/Nodes.lua').read_text()
    out = {}
    for oid, kind, name in re.findall(r'\[(\d+)\]=\{kind="(\w+)",name="([^"]+)"', t):
        out[int(oid)] = (kind, name)
    return out

def unpack(c): return (c // 1000000) / 1e4, ((c // 100) % 10000) / 1e4

def extras_block(t, table):
    s = t[t.index(table):]
    blk = s[s.index('{ "Herb Gathering", {'):]
    blk = blk[:blk.index('} },')]
    out = []
    for m, v in re.findall(r'\[(\d+)\] = \{([^}]*)\}', blk):
        vals = [int(x) for x in v.split(',') if x.strip()]
        assert len(vals) % 2 == 0, (table, m)
        out += [(int(m), vals[i], vals[i + 1]) for i in range(0, len(vals), 2)]
    return out

def crafted_points(by_name):
    t = (root / 'tools/data/gathermate' / CRAFTED).read_text()
    gid = {v: k for k, v in GM2_HERBS.items()}
    out = []
    for m in re.finditer(r'\{ name = "([^"]+)", cat = "herb",.*?maps = \{(.*?)\n    \} \},', t, re.S):
        name = m.group(1)
        assert name in by_name, f'unknown CraftedGather herb {name}'
        for zone, vals in re.findall(r'\[(\d+)\] = \{([^}]*)\}', m.group(2)):
            v = [float(x) for x in vals.split(',') if x.strip()]
            assert len(v) % 2 == 0, (name, zone)
            out += [(int(zone), name, v[i], v[i + 1]) for i in range(0, len(v), 2)]
    return out

def main():
    nodes = node_names()
    by_name = {}
    for oid, (kind, name) in nodes.items():
        if kind == 'herb': by_name.setdefault(name, []).append(oid)
    seen = {}  # (name, map) -> list of (x, y)
    for f in EXISTING:
        t = strip_comments((root / 'Data' / f).read_text())
        i = t.index('{', t.index('spawns =') if 'addon.spawns' in t else t.index('local extra'))
        for oid, zones in lua_table(t, i).items():
            if oid not in nodes or nodes[oid][0] != 'herb': continue
            for m, pts in zones.items():
                seen.setdefault((nodes[oid][1], m), []).extend(zip(pts[0::2], pts[1::2]))
    et = (root / 'tools/data/gathermate' / EXTRAS).read_text()
    moved_keys = {(m, c, g) for m, c, g in extras_block(et, 'ns.MOVED')}
    removed = {}  # name -> map -> [x, y, ...]
    for m, c, g in sorted(moved_keys):
        name = GM2_HERBS[g]; x, y = unpack(c)
        removed.setdefault(name, {}).setdefault(m, []).extend((x, y))
        near = seen.get((name, m), [])
        seen[(name, m)] = [(a, b) for a, b in near if (a - x) ** 2 + (b - y) ** 2 >= MOVED_RADIUS2]
    def gm(points, check_moved=True):
        out = []
        for m, c, g in points:
            name = GM2_HERBS.get(g)
            assert name and name in by_name, f'unknown GatherMate herb {g}'
            out.append((m, name) + unpack(c) + (check_moved,))
        return out
    sources = [(EXTRAS, gm(extras_block(et, 'ns.SPAWNS'), False))]
    for f in INPUTS:
        t = (root / 'tools/data/gathermate' / f).read_text()
        sources.append((f, gm([(m, int(c), int(g)) for m, zone in lua_table(t, t.index('{')).items()
                               for c, g in sorted(zone.items())])))
    sources.append((CRAFTED, [p + (True,) for p in crafted_points(by_name)]))
    added, stats, skipped_moved = {}, {}, 0
    for f, points in sources:
        for m, name, x, y, check_moved in points:
                bad = removed.get(name, {}).get(m, [])
                if check_moved and any((bad[i] - x) ** 2 + (bad[i + 1] - y) ** 2 < MOVED_RADIUS2 for i in range(0, len(bad), 2)):
                    skipped_moved += 1; continue
                if not (0 < x < 1 and 0 < y < 1): continue
                near = seen.setdefault((name, m), [])
                if any((a - x) ** 2 + (b - y) ** 2 < RADIUS2 for a, b in near): continue
                near.append((x, y))
                added.setdefault(min(by_name[name]), {}).setdefault(m, []).extend((round(x, 4), round(y, 4)))
                stats[f] = stats.get(f, 0) + 1
    total = sum(len(p) // 2 for z in added.values() for p in z.values())
    out = ['-- Herb spots from GatherMate2_Data that Nexus\'s spawn list was missing (generated by',
           '-- tools/bake_gathermate_herbs.py; do not edit). Sources: GatherMate2_Data v43.0 (forever) and',
           '-- GatherMate2_Data Wowhead Classic 2026-12-10 (Forever); authors kagaro, Xinhuan, Spinx, Marrtin;',
           '-- GatherMateExtras 1.12.1; CraftedGather 0.2.38 Forever (GatherLite 8.2.0, MIT, (c) 2019 Wuild).',
           f'-- {total} spots, each kept only when no spawn of the same herb was within 0.5% of the map.',
           '-- Also removes spots Nexus had at Wowhead points that sit off the Forever map (from GatherMateExtras).',
           'local _, N = ...', 'local moved = {']
    for name in sorted(removed):
        out.append(f' [{name!r}]={{'.replace("'", '"') if "'" not in name else f' ["{name}"]={{')
        for m in sorted(removed[name]):
            out.append(f'  [{m}]={{' + ','.join(f'{v:g}' for v in removed[name][m]) + '},')
        out.append(' },')
    out += ['}', 'local extra = {']
    for oid in sorted(added):
        out.append(f' -- {nodes[oid][1]}')
        out.append(f' [{oid}]={{')
        for m in sorted(added[oid]):
            out.append(f'  [{m}]={{' + ','.join(f'{v:g}' for v in added[oid][m]) + '},')
        out.append(' },')
    out += ['}', 'N.spawns = N.spawns or {}', 'local dropped = 0',
            'for object, zones in pairs(N.spawns) do',
            ' local kind = N.nodeTypes and N.nodeTypes[object]',
            ' local bad = kind and moved[kind.name]',
            ' if bad then for map, pts in pairs(bad) do',
            '  local list = zones[map]',
            '  if list then',
            '   local keep = {}',
            '   for i = 1, #list - 1, 2 do',
            '    local x, y, off = list[i], list[i+1], false',
            '    for j = 1, #pts - 1, 2 do',
            '     local dx, dy = pts[j] - x, pts[j+1] - y',
            f'     if dx*dx + dy*dy < {MOVED_RADIUS2:.8f} then off = true break end',
            '    end',
            '    if off then dropped = dropped + 1 else keep[#keep+1] = x; keep[#keep+1] = y end',
            '   end',
            '   zones[map] = keep',
            '  end',
            ' end end',
            'end',
            'N.movedGatherMateHerbSpots = dropped', 'local count = 0',
            'for object, zones in pairs(extra) do',
            ' N.spawns[object] = N.spawns[object] or {}',
            ' for map, pts in pairs(zones) do',
            '  local list = N.spawns[object][map] or {}',
            '  N.spawns[object][map] = list',
            '  for i = 1, #pts do list[#list+1] = pts[i] end',
            '  count = count + #pts / 2',
            ' end',
            'end',
            'N.extraGatherMateHerbSpots = count', '']
    (root / 'Data/SpawnsGatherMate.lua').write_text('\n'.join(out))
    print(f'SpawnsGatherMate.lua: {total} new spots;', stats, f'moved points skipped: {skipped_moved}; moved list: {len(moved_keys)}')
    for oid in sorted(added, key=lambda o: nodes[o][1]):
        print(f'  {nodes[oid][1]}: {sum(len(p)//2 for p in added[oid].values())}')

if __name__ == '__main__':
    main()
