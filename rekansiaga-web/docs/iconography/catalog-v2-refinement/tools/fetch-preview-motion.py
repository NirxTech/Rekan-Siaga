"""Download a pinned, self-contained preview-only bundle; never run npm install."""
from pathlib import Path
import urllib.request, json, hashlib

root=Path(__file__).resolve().parent.parent
target=root/'vendor/animateicons'
target.mkdir(parents=True,exist_ok=True)
base='https://cdn.jsdelivr.net/npm/@animateicons/vanilla@0.2.0/'
items=[]
for name in ['dist/cdn/lucide.js','LICENSE','THIRD_PARTY_NOTICES.md','package.json']:
    request=urllib.request.Request(base+name,headers={'User-Agent':'RekanSiaga-local-prototype-review'})
    with urllib.request.urlopen(request,timeout=30) as response:
        data=response.read()
    filename=Path(name).name
    (target/filename).write_bytes(data)
    items.append({'url':base+name,'local':filename,'bytes':len(data),'sha256':hashlib.sha256(data).hexdigest()})
(target/'provenance.json').write_text(json.dumps({'package':'@animateicons/vanilla','version':'0.2.0','purpose':'Local isolated preview only; not installed in app; no npm/lockfile changes','files':items},indent=2)+'\n',encoding='utf-8')
print(json.dumps(items))
