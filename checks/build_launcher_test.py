from pathlib import Path
r=Path(__file__).resolve().parent
source=(r.parent/'launcher.lua').read_text()
harness=(r/'launcher_harness_v0.3.5.luau').read_text()
assert ']==========]' not in source
(r/'test_launcher_v0.3.5.local.luau').write_text('local SOURCE=[==========['+source+']==========]\n'+harness)
