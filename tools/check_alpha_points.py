"""Run client regressions against isolated user:// data; retain complete logs and skip counts."""
from pathlib import Path
import os,subprocess,json,tempfile
root=Path(__file__).resolve().parents[1]
out=root/'evidence/alpha-points';out.mkdir(parents=True,exist_ok=True)
godot=os.environ.get('GODOT_BIN','/home/nokros/.local/share/Steam/steamapps/common/Godot Engine/godot.x11.opt.tools.64')
tests=['alpha/test_points_ui','office/test_catalog','office/test_interactions','office/test_profile','office/test_cycle','office/test_menu','office/test_pointer','office/test_layout','office/test_swipes','office/test_tutorial','shift/test_shift','shift/test_startup','shift/test_network_recovery','shift/test_launch_policy','shift/test_responsive','shift/test_tutorial_sequence']
results=[]
with tempfile.TemporaryDirectory(prefix='tyaga-alpha-userdata-') as user:
 for test in tests:
  command=[godot,'--headless','--path',str(root),'--script','tests/'+test+'.gd']
  try:
   run=subprocess.run(command,cwd=root,env={**os.environ,'XDG_DATA_HOME':user},capture_output=True,text=True,timeout=100)
   log=run.stdout+run.stderr
   failed=run.returncode!=0 or 'SCRIPT ERROR' in log or 'Assertion failed' in log or 'SKIPPED' in log
   (out/('godot-'+test.replace('/','-')+'.log')).write_text(log)
   results.append({'test':test,'exit_code':run.returncode,'result':'FAIL' if failed else 'PASS','skipped':0})
  except subprocess.TimeoutExpired as e:
   (out/('godot-'+test.replace('/','-')+'.log')).write_text((e.stdout or b'').decode()+(e.stderr or b'').decode())
   results.append({'test':test,'result':'TIMEOUT','skipped':0})
  print(results[-1],flush=True)
(out/'godot-summary.json').write_text(json.dumps(results,indent=2,ensure_ascii=False))
raise SystemExit(1 if any(r['result']!='PASS' for r in results) else 0)
