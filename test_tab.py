#!/usr/bin/env python3
"""Host test of the real Tab dispatch core with mocked OS calls, no input injection."""
from pathlib import Path
import os,subprocess,tempfile
root=Path(__file__).resolve().parent
sdk=Path(os.environ.get('DEVECO_HOME','/Applications/DevEco-Studio.app/Contents'))/'sdk/default/openharmony'
with tempfile.TemporaryDirectory(prefix='barley-tab-test-') as td:
 tmp=Path(td);(tmp/'multimodalinput').symlink_to(sdk/'native/sysroot/usr/include/multimodalinput',target_is_directory=True)
 exe=tmp/'test'
 subprocess.run(['clang++','-std=c++17','-Wall','-Wextra','-Werror','-I',str(tmp),str(root/'test_tab.cpp'),'-o',str(exe)],check=True)
 subprocess.run([str(exe)],check=True)
print('PASS: six native-core cases; prompt once, no delayed dispatch, Tab down/up, error release, query failure, release failure')
