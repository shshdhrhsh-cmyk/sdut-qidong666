"""Build artifacts in build/ only. The working source and backups stay untouched."""
import os
import re
import subprocess
import sys
from pathlib import Path

from prepare import ROOT, restore

OUT = ROOT/'build'


def run(*cmd):
    result = subprocess.run(cmd,cwd=ROOT,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,
                            text=True,encoding='utf-8',errors='replace')
    print(result.stdout,end='')
    result.check_returncode()
    if re.search(r'(?:SCRIPT ERROR:|^ERROR:|SHADER ERROR:)',result.stdout,re.M):
        raise RuntimeError('See engine log above')


def build():
    restore()
    OUT.mkdir(exist_ok=True)
    godot = [os.environ.get('GODOT','godot'),'--headless','--path','Godot']
    run(*godot,'--import')
    run(*godot,'--fixed-fps','60','-s','../tools/smoke.gd')
    run(*godot,'-s','../tools/snapshot.gd','--quit-after','2','--',str(OUT))
    for script in ['model.py','viewer.py']:
        run(sys.executable,str(ROOT/'tools'/script))


if __name__=='__main__':
    build()
