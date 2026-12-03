#!/usr/bin/env python3
"""Build with locally installed DevEco tools. No automatic signing or device operations."""
from pathlib import Path
import os, shutil, subprocess, json, hashlib
root=Path(__file__).resolve().parent
home=Path(os.environ.get('DEVECO_HOME','/Applications/DevEco-Studio.app/Contents'))
profile=root/'app/build-profile.json5'
if not profile.exists(): shutil.copy2(root/'build-profile.template.json5',profile)
# Refresh only the public source manifest. Signing configuration is intentionally excluded.
manifest={}
for base in [root/'app/AppScope',root/'app/entry/src/main']:
 for f in sorted(base.rglob('*')):
  if f.is_file() and f.name!='source-manifest.json': manifest[str(f.relative_to(root))]=hashlib.sha256(f.read_bytes()).hexdigest()
(root/'app/entry/src/main/resources/rawfile/source-manifest.json').write_text(json.dumps(manifest,sort_keys=True,indent=2)+'\n')
env=dict(os.environ,JAVA_HOME=str(home/'jbr/Contents/Home'),DEVECO_SDK_HOME=str(home/'sdk'),DEVECO_NODE_HOME=str(home/'tools/node'))
env['PATH']=str(home/'tools/node/bin')+os.pathsep+env['PATH']
for command in [[home/'tools/ohpm/bin/ohpm','install','--all'],[home/'tools/node/bin/node',home/'tools/hvigor/bin/hvigorw.js','--mode','module','-p','product=default','-p','module=entry@default','-p','buildMode=debug','assembleHap','--no-daemon']]:
 subprocess.run([str(x) for x in command],cwd=root/'app',env=env,check=True)
print('Build complete. Device installation requires your own legitimate Huawei signing profile.')
