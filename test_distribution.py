#!/usr/bin/env python3
"""Mac-side installer regression checks; fake bm boundary, never a device install."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import shlex
import shutil
import subprocess
import tempfile

parser = argparse.ArgumentParser()
parser.add_argument('--hap', required=True, type=Path)
args = parser.parse_args()
artifact = args.hap.resolve()
assert hashlib.sha256(artifact.read_bytes()).hexdigest() == '44ead10e2e1ce1db2d2a44d98618f2330fb0c285b8537cc40062c4a5721e3ff2'
script = Path(__file__).resolve().parent / 'distribution/install-barleyboard-0.0.4.sh'
subprocess.run(['/bin/sh', '-n', str(script)], check=True)
passed = []
with tempfile.TemporaryDirectory(prefix='barley-distribution-test-') as temporary:
    for scenario in ['success', 'download-failure', 'bad-hash', 'bm-denied', 'bm-error-zero-exit', 'ambiguous-output']:
        case = Path(temporary) / scenario
        case.mkdir()
        binaries = case / 'bin'
        binaries.mkdir()
        stage = case / 'stage with spaces'
        called = case / 'bm-args.json'
        # Intercept mktemp so tests do not write to the actual user's home.
        wrappers = {
            'mktemp': '#!/bin/sh\nmkdir ' + shlex.quote(str(stage)) + '\nprintf "%s\\n" ' + shlex.quote(str(stage)) + '\n',
            'curl': '''#!/usr/bin/env python3
import os,sys,shutil
from pathlib import Path
scenario=os.environ['BARLEY_TEST_CASE']
if scenario=='download-failure': sys.exit(22)
target=Path(sys.argv[sys.argv.index('--output')+1])
if scenario=='bad-hash': target.write_bytes(b'synthetic corrupted download')
else: shutil.copyfile(os.environ['BARLEY_TEST_HAP'],target)
''',
            'bm': '''#!/usr/bin/env python3
import os,sys,json,hashlib
from pathlib import Path
args=sys.argv[1:]
assert args[:3]==['install','-r','-p'] and len(args)==4
assert hashlib.sha256(Path(args[3]).read_bytes()).hexdigest()=='44ead10e2e1ce1db2d2a44d98618f2330fb0c285b8537cc40062c4a5721e3ff2'
Path(os.environ['BARLEY_TEST_CALLED']).write_text(json.dumps(args))
scenario=os.environ['BARLEY_TEST_CASE']
if scenario=='bm-denied': print('error: permission denied');sys.exit(1)
if scenario=='bm-error-zero-exit': print('error: install parse failed.');sys.exit(0)
if scenario=='ambiguous-output': print('Request queued.');sys.exit(0)
print('install bundle successfully.')
'''
        }
        for name, body in wrappers.items():
            wrapper = binaries / name
            wrapper.write_text(body)
            wrapper.chmod(0o700)
        env = dict(os.environ, PATH=str(binaries)+os.pathsep+os.environ['PATH'],
                   BARLEY_TEST_CASE=scenario, BARLEY_TEST_HAP=str(artifact), BARLEY_TEST_CALLED=str(called))
        result = subprocess.run(['/bin/sh', str(script)], env=env, capture_output=True, text=True)
        assert (result.returncode == 0) == (scenario == 'success'), scenario
        assert called.exists() == (scenario not in ['download-failure', 'bad-hash']), scenario
        assert stage.exists() == (scenario != 'success'), scenario
        if scenario != 'success':
            assert 'STOP:' in result.stderr
        passed.append(scenario)
print(json.dumps({'scope':'Mac shell tests with synthetic command boundaries, NOT HarmonyOS installation', 'passed':len(passed),'tests':passed}))
