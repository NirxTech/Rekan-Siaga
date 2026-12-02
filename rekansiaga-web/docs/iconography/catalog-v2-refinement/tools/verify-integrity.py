"""Read protected sources; write only v2 integrity and validation evidence."""
from pathlib import Path
from html.parser import HTMLParser
from urllib.parse import urlsplit, unquote
import hashlib, json, subprocess, csv

root=Path(__file__).resolve().parent.parent
workspace=root.parents[3]
expected={
 'rekansiaga-web':(413,'e62bbde3c1def40ea3c708bc4492ea67df890c4882af27951b8dfb6a9a0c42e4'),
 'rekansiaga-mobile-shared':(100,'93908fe325aa0dde0ad69274ad0274bff87bbac658148d7c2e8922b45b73ebe4')
}
checks=[]
def digest_files(base,paths):
 h=hashlib.sha256();n=0
 for p in paths:
  if p.is_file():h.update(p.relative_to(base).as_posix().encode());h.update(p.read_bytes());n+=1
 return n,h.hexdigest()
for repo,(count,before) in expected.items():
 base=workspace/repo;paths=[]
 for sub in ['src','lib','public','assets','scripts','supabase','docs/qa/gate7-react']:paths.extend(sorted((base/sub).rglob('*')))
 paths.extend(p for p in sorted(base.iterdir()) if p.is_file() and p.suffix in ['.json','.yaml','.yml','.html','.lock','.toml','.ts','.mjs'])
 n,after=digest_files(base,paths)
 assert (n,after)==(count,before),repo+' protected fingerprint changed'
 checks.append({'repo':repo,'count':n,'before':before,'after':after,'unchanged':True})
baselines=[]
for sub,count,before in [
 ('brand-exploration/gate-6-prototype',52,'eabc62d383ab4c4684dccd5d4479af0c86e99d1e57bcf8ad6fe5e958e32c8151'),
 ('rekansiaga-web/docs/iconography/catalog-v1',143,'5116f09ec59636128038f233bd762c95d13073b6decfc08f4bc51e725bed113a')]:
 base=workspace/sub;n,after=digest_files(base,sorted(base.rglob('*')))
 assert (n,after)==(count,before),'Baseline changed: '+sub
 baselines.append({'path':sub,'count':n,'before':before,'after':after,'unchanged':True})
logo_hash='9e91c8f01318fc1a03ab30804eb745f3e6d1cf0a896644d3e6e49b307b9b6a5a'
logos=[]
for p in [workspace/'Logo-RekanSiaga/Logo RekanSiaga.png',workspace/'rekansiaga-web/public/brand/logo-RekanSiaga.png',root/'assets/logo-final.png']:
 actual=hashlib.sha256(p.read_bytes()).hexdigest();assert actual==logo_hash,'Logo changed'
 logos.append({'path':p.relative_to(workspace).as_posix(),'sha256':actual,'bytes':p.stat().st_size})
def git_status(repo):
 return subprocess.check_output(['git','-c','safe.directory='+str(workspace/repo).replace('\\','/'),'-C',str(workspace/repo),'status','--porcelain','--untracked-files=all'],text=True).splitlines()
web_status=git_status('rekansiaga-web');mobile_status=git_status('rekansiaga-mobile-shared')
outside=[s for s in web_status if 'docs/iconography/catalog-v2-refinement/' not in s]
assert len(outside)==199,'Unexpected working-tree entry count outside v2'
assert not mobile_status,'Flutter working tree changed'
integrity={'date':'2026-11-10','scope':'Isolated iconography prototype refinement only','status':'PASS_INTEGRITY',
 'checks':checks,'preservedBaselines':baselines,'logos':logos,
 'algorithm':'SHA256: ordered relative POSIX filename bytes followed by file bytes. Protected directories in listed order, then sorted root manifests/configs; complete baselines sorted recursively.',
 'protectedDirectories':['src','lib','public','assets','scripts','supabase','docs/qa/gate7-react'],
 'rootSuffixes':['.json','.yaml','.yml','.html','.lock','.toml','.ts','.mjs'],
 'workingTree':{'webEntriesOutsideV2':len(outside),'knownBeforeCount':199,'countMatches':True,'note':'Count comparison plus protected hashes, not a saved bytewise comparison of all Git status lines. Preexisting Gate 7 edits are retained.','flutterClean':True},
 'applicationTestsRerun':False,'dependenciesInstalled':False,'applicationMigrationStarted':False,'flutterChanged':False,'backendWrites':0,'committed':False,'deployed':False}
(root/'integrity.json').write_text(json.dumps(integrity,indent=2)+'\n',encoding='utf-8')

class LocalRefs(HTMLParser):
 def __init__(self):super().__init__();self.refs=[]
 def handle_starttag(self,tag,attrs):
  for key,value in attrs:
   if value and key in ['src','href']:self.refs.append(value)
missing=[];ref_count=0
for p in sorted(root.rglob('*.html')):
 parser=LocalRefs();parser.feed(p.read_text(encoding='utf-8'))
 for value in parser.refs:
  u=urlsplit(value)
  if u.scheme or u.netloc or not u.path:continue
  target=(p.parent/unquote(u.path)).resolve();ref_count+=1
  if not target.is_file():missing.append({'page':p.relative_to(root).as_posix(),'reference':value})
assert not missing,'Missing local HTML references: '+str(missing)
for name in ['gallery-validation.json','prototype-validation.json','svg-validation.json']:
 data=json.loads((root/name).read_text(encoding='utf-8'));assert data['status'].startswith('PASS'),name
js_files=[p for base in ['src','tools','prototype-before','prototype-after'] for p in (root/base).glob('*') if p.suffix in ['.js','.mjs']]
for p in js_files:subprocess.run(['node','--check',str(p)],check=True,capture_output=True)
gallery=json.loads((root/'gallery-validation.json').read_text());prototype=json.loads((root/'prototype-validation.json').read_text())
images=gallery['screenshots']+prototype['screenshots'];assert len(set(images))==60
rows=list(csv.DictReader((root/'REVISED-CATALOG.csv').open(encoding='utf-8-sig',newline='')))
summary={'date':'2026-11-10','status':'PASS_PREVIEW_REFINEMENT_READY_FOR_OWNER_REVIEW','catalogForms':len(rows),'customSVGs':6,'refinedCustom':5,'retainedCustom':1,
 'prototypePairs':len(prototype['pairs']),'gate7SnapshotPages':gallery['staticPages'],'actualBrowserScreenshots':len(images),
 'localHTMLReferencesChecked':ref_count,'missingLocalReferences':missing,'syntaxCheckedPreviewScripts':len(js_files),
 'galleryStatus':gallery['status'],'prototypeStatus':prototype['status'],'svgStatus':'PASS_STRUCTURAL_SVG','integrityStatus':integrity['status'],
 'build':'PASS_STATIC_PREVIEW','applicationTestsRerun':False,'ownerApproved':False,'userStudyPerformed':False,'flutterP0Open':True,'reactMigrationStarted':False,'deployed':False}
(root/'validation-summary.json').write_text(json.dumps(summary,indent=2)+'\n',encoding='utf-8')
print(json.dumps(summary))
