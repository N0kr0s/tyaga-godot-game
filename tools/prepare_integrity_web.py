"""Build an isolated browser harness from the real GameAPI; no production API calls."""
from pathlib import Path
import shutil, subprocess
root = Path(__file__).resolve().parents[1]
project = Path('/tmp/tyaga-integrity-web-project')
output = Path('/tmp/tyaga-integrity-web')
project.mkdir(exist_ok=True)
output.mkdir(exist_ok=True)
shutil.copytree(root / 'tests/web/integrity_harness', project, dirs_exist_ok=True, ignore=shutil.ignore_patterns('.gdignore'))
for name in ['scripts/network/game_api.gd','scripts/network/game_launch.gd','tests/shift/fake_recovery_api.gd','tests/shift/fake_launch_api.gd']:
    dest = project / name
    dest.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(root / name, dest)
preset = '[preset.0]\nname="Web"\nplatform="Web"\nrunnable=true\nexport_filter="all_resources"\ninclude_filter=""\nexclude_filter=""\n[preset.0.options]\nvariant/thread_support=false\nvram_texture_compression/for_desktop=true\nvram_texture_compression/for_mobile=false\n'
(project / 'export_presets.cfg').write_text(preset)
godot = '/home/nokros/.local/share/Steam/steamapps/common/Godot Engine/godot.x11.opt.tools.64'
subprocess.run([godot, '--headless', '--path', str(project), '--editor', '--import', '--quit'], check=True)
subprocess.run([godot, '--headless', '--path', str(project), '--export-debug', 'Web', str(output / 'index.html')], check=True)
