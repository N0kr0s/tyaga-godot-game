"""Export the actual tutorial component with an offline input/persistence harness."""
from pathlib import Path
import shutil
import subprocess
root = Path(__file__).resolve().parents[1]
project = Path('/tmp/tyaga-tutorial-web-project')
output = Path('/tmp/tyaga-tutorial-web')
project.mkdir(exist_ok=True)
output.mkdir(exist_ok=True)
shutil.copytree(root / 'tests/web/tutorial_harness', project, dirs_exist_ok=True,
                ignore=shutil.ignore_patterns('.gdignore'))
for name in ['scripts/office/tutorial_overlay.gd', 'scripts/office/tutorial_progress.gd',
             'scenes/office/tutorial_overlay.tscn', 'scripts/shift/tutorial_sequence.gd',
             'videos/tutorial1.ogv', 'videos/tutorial2.ogv', 'videos/tutorial3.ogv', 'videos/tutorial4.ogv']:
    target = project / name
    target.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(root / name, target)
(project / 'export_presets.cfg').write_text(
    '[preset.0]\nname="Web"\nplatform="Web"\nrunnable=true\n'
    'export_filter="all_resources"\ninclude_filter=""\nexclude_filter=""\n'
    '[preset.0.options]\nvariant/thread_support=false\n'
    'vram_texture_compression/for_desktop=true\nvram_texture_compression/for_mobile=false\n')
godot = '/home/nokros/.local/share/Steam/steamapps/common/Godot Engine/godot.x11.opt.tools.64'
subprocess.run([godot, '--headless', '--path', str(project), '--editor', '--import', '--quit'], check=True)
subprocess.run([godot, '--headless', '--path', str(project), '--export-debug', 'Web', str(output / 'index.html')], check=True)
