"""Keep the existing MIT-licensed three.js distribution and refresh its payload."""
import base64
import gzip
from pathlib import Path

root = Path(__file__).resolve().parents[1]
page = root/'双击预览校园.html'
source = page.read_text()
license_text = source[source.index('<!-- The MIT License'):].split('-->',1)[0]+'-->'
runtime = source[source.index('<script>const T='):].split('return OrbitControls;\n})();',1)[0]
runtime = license_text+'\n'+runtime+'return OrbitControls;\n})();\n</script>'
data = (root/'build/SDUT-Campus.glb').read_bytes()
packed = base64.b64encode(gzip.compress(data,compresslevel=6,mtime=0)).decode()
template = Path(__file__).with_suffix('.template').read_text()
output = template.replace('<!-- runtime -->',runtime).replace('{{MODEL}}',packed)
(root/'build'/page.name).write_text(output)
print(len(output.encode()),'viewer bytes')
