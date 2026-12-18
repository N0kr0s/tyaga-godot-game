"""Build an isolated web review of real scenes, with synthetic data and no production API."""
from pathlib import Path
import subprocess, re
root=Path(__file__).resolve().parents[1]
project=Path('/tmp/tyaga-alpha-web-project');project.mkdir(exist_ok=True)
output=Path('/tmp/tyaga-alpha-web');output.mkdir(exist_ok=True)
for entry in root.iterdir():
    if entry.name in {'.git','.godot','evidence','project.godot','export_presets.cfg','.env'} or entry.name.startswith('.'):continue
    target=project/entry.name
    if not target.exists():target.symlink_to(entry,target_is_directory=entry.is_dir())
config=(root/'project.godot').read_text()
config=re.sub(r'config/name=.*','config/name="TYAGA Alpha UI isolated"',config)
config=re.sub(r'config/icon=.*','config/icon="res://web/assets/loader-landscape-v1.png"',config)
config=re.sub(r'theme/custom_font=.*','theme/custom_font="res://assets/shift/ui/LiberationSans-Regular.ttf"',config)
config=re.sub(r'run/main_scene=.*','run/main_scene="res://tests/alpha/main.tscn"',config)
(project/'project.godot').write_text(config)
(project/'export_presets.cfg').write_text('[preset.0]\nname="Web"\nplatform="Web"\nrunnable=true\nexport_filter="all_resources"\ninclude_filter="data/office/*.cfg,data/shift/*.cfg"\nexclude_filter="evidence/*"\n[preset.0.options]\nvariant/thread_support=false\nvram_texture_compression/for_desktop=true\nvram_texture_compression/for_mobile=false\n')
godot='/home/nokros/.local/share/Steam/steamapps/common/Godot Engine/godot.x11.opt.tools.64'
subprocess.run([godot,'--headless','--path',str(project),'--editor','--import','--quit'],check=True)
subprocess.run([godot,'--headless','--path',str(project),'--export-debug','Web',str(output/'index.html')],check=True)
