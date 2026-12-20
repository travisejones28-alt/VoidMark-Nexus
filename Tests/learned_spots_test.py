"""Check tools/bake_learned_spots.py against a sample SavedVariables file (writes only to a temp folder)."""
from pathlib import Path
import sys, tempfile, subprocess

root = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(root / 'tools'))
import bake_learned_spots as bl

SAMPLE = r'''
VoidMarkNexusDB = {
	["settings"] = {
		["learn"] = true,
	},
	["nodes"] = {
		[1411] = {
			["1618:100:100"] = {
				["y"] = 0.0123,
				["object"] = 1618,
				["at"] = 1766200000,
				["x"] = 0.0456,
			},
			["1618:200:150"] = {
				["object"] = 1618, ["x"] = 0.4, ["y"] = 0.3, ["at"] = 1766200001,
			},
			["99999:1:1"] = {
				["object"] = 99999, ["x"] = 0.5, ["y"] = 0.5,
			},
		},
		[1423] = {
			["176641:68:320"] = {
				["object"] = 176641, ["x"] = 0.137, ["y"] = 0.641,
			},
		},
	},
	["note"] = "a \"quoted\" -- not a comment",
}
VoidMarkNexusChar = nil
'''

with tempfile.TemporaryDirectory() as d:
    d = Path(d)
    sv = d / 'VoidMarkNexus.lua'; sv.write_text(SAMPLE)
    bl.STORE = d / 'learned_spots.txt'; bl.OUT = d / 'SpawnsLearned.lua'
    got = bl.read_saved(sv)
    assert sorted(got) == [(1618, 1411, 0.0456, 0.0123), (1618, 1411, 0.4, 0.3), (99999, 1411, 0.5, 0.5), (176641, 1423, 0.137, 0.641)], got
    bl.main([str(sv)])
    store = bl.STORE.read_text()
    assert '1618 1411 0.0456 0.0123' in store and '99999' not in store, store
    out = bl.OUT.read_text()
    assert 'N.extraLearnedSpots' in out
    assert '0.0456,0.0123' in out, 'new Peacebloom spot shipped'
    assert '[1423]' not in out, 'off-map Plaguebloom spot not shipped'
    bl.main([])  # rebuild from the store alone keeps the spot
    assert '0.0456,0.0123' in bl.OUT.read_text()
    lua = 'local N={} assert(loadfile(%r))("x",N) assert(N.spawns[1618][1411][1]==0.0456) assert(N.extraLearnedSpots>=1) print("lua ok")' % str(bl.OUT)
    r = subprocess.run(['lua5.1', '-e', lua], capture_output=True, text=True)
    assert r.returncode == 0 and 'lua ok' in r.stdout, r.stderr
print('PASS learned spots bake: reads SavedVariables, keeps store, skips known/off-map spots')
