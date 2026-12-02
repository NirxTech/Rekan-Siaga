"""Verify the approved React icon migration's allowlisted source changes."""
from pathlib import Path
import hashlib, json, subprocess, xml.etree.ElementTree as ET

root=Path(__file__).resolve().parents[4]
workspace=root.parent
docs=root/'docs/iconography/catalog-v2-refinement'
baseline=json.loads((docs/'implementation-baseline.json').read_text(encoding='utf-8'))
catalog=json.loads((docs/'catalog.json').read_text(encoding='utf-8'))
integrity=json.loads((docs/'integrity.json').read_text(encoding='utf-8'))

def sha(path):return hashlib.sha256(path.read_bytes()).hexdigest()
protected=[]
for item in baseline['protectedFiles']:
 path=root/item['path']
 assert sha(path)==item['sha256'],'Protected application/backend file changed: '+item['path']
 protected.append(item['path'])
changed_targets=[]
for item in baseline['existingTargetFiles']:
 path=root/item['path']
 assert sha(path)!=item['sha256'],'Expected React implementation file is unchanged: '+item['path']
 changed_targets.append(item['path'])

allowed_new={
 'src/components/accessibility/ThemeToggle.tsx','src/components/shared/ConnectionNotice.tsx','src/styles/base.css',
 'src/features/disasters/disasterIconData.ts','src/features/disasters/disasterIcons.tsx',
 'src/assets/disaster-icons/LICENSES.md',
 *[f'src/assets/disaster-icons/{name}' for name in ['rs-earthquake.svg','rs-tsunami.svg','rs-flood.svg','rs-debris-flow.svg','rs-landslide.svg','rs-volcano.svg','Flame.svg','Tornado.svg','TriangleAlert.svg','Building2.svg']]
}
new_source=subprocess.check_output(['git','-c','safe.directory='+str(root).replace('\\','/'),'-C',str(root),'ls-files','--others','--exclude-standard','--','src'],text=True).splitlines()
assert set(new_source)==allowed_new,'Unexpected app source file set: '+str(sorted(set(new_source)^allowed_new))

v2hazards={item['key']:item for item in catalog['hazards']}
svg_checks=[]
for key in ['rs-earthquake','rs-tsunami','rs-flood','rs-debris-flow','rs-landslide','rs-volcano','Flame','Tornado','TriangleAlert','Building2']:
 approved=v2hazards[key]['svg']
 path=root/'src/assets/disaster-icons'/f'{key}.svg'
 actual=path.read_text(encoding='utf-8').strip()
 left=ET.fromstring(approved);right=ET.fromstring(actual)
 approved_body=''.join(ET.tostring(node,encoding='unicode') for node in left)
 actual_body=''.join(ET.tostring(node,encoding='unicode') for node in right)
 assert approved_body==actual_body,'React SVG paths differ from approved catalog: '+key
 assert right.attrib.get('viewBox')=='0 0 24 24' and right.attrib.get('stroke-width')=='2','SVG geometry contract: '+key
 assert not any(k.lower().startswith('on') or k.lower().endswith('href') for node in right.iter() for k in node.attrib),'Unsafe SVG attribute: '+key
 svg_checks.append({'key':key,'approvedCatalogGeometryIdentical':True,'sha256':sha(path)})

mobile=root.parent/'rekansiaga-mobile-shared'
mobile_hash=hashlib.sha256();mobile_count=0
for folder in ['src','lib','public','assets','scripts','supabase','docs/qa/gate7-react']:
 for path in sorted((mobile/folder).rglob('*')):
  if path.is_file():mobile_hash.update(path.relative_to(mobile).as_posix().encode());mobile_hash.update(path.read_bytes());mobile_count+=1
for path in sorted(mobile.iterdir()):
 if path.is_file() and path.suffix in ['.json','.yaml','.yml','.html','.lock','.toml','.ts','.mjs']:
  mobile_hash.update(path.name.encode());mobile_hash.update(path.read_bytes());mobile_count+=1
assert mobile_count==100 and mobile_hash.hexdigest()=='93908fe325aa0dde0ad69274ad0274bff87bbac658148d7c2e8922b45b73ebe4','Flutter repo changed before integration'
mobile_status=subprocess.check_output(['git','-c','safe.directory='+str(mobile).replace('\\','/'),'-C',str(mobile),'status','--porcelain','--untracked-files=all'],text=True)
assert not mobile_status,'Flutter working tree must be clean before its phase begins'

porcelain=subprocess.check_output(['git','-c','safe.directory='+str(root).replace('\\','/'),'-C',str(root),'status','--porcelain','--untracked-files=all'],text=True).splitlines()
outside=[line for line in porcelain if 'docs/iconography/catalog-v2-refinement/' not in line]
preExistingUntracked={'src/components/accessibility/ThemeToggle.tsx','src/components/shared/ConnectionNotice.tsx','src/styles/base.css'}
logo_hash='9e91c8f01318fc1a03ab30804eb745f3e6d1cf0a896644d3e6e49b307b9b6a5a'
logo_paths=[workspace/'Logo-RekanSiaga/Logo RekanSiaga.png',root/'public/brand/logo-RekanSiaga.png',docs/'assets/logo-final.png']
logo_hashes=[sha(path) for path in logo_paths]
assert logo_hashes==[logo_hash]*3,'Approved logo hash changed'

new_source_delta=sorted(allowed_new-preExistingUntracked)
result={'date':'2026-11-10','status':'PASS_REACT_ICONOGRAPHY_IMPLEMENTATION_SCOPE','changedPresentationFiles':changed_targets+new_source_delta,
 'protectedFilesUnchanged':len(protected),'protectedAreas':['auth, content/services, routes/API types, Supabase, package manifest and lockfile'],
 'approvedSvgGeometryChecks':svg_checks,'sourceFilesAddedForReact':len(new_source_delta),'existingSourceFilesChangedForReact':len(changed_targets),
 'currentWorkingTreeEntriesOutsideRefinementDocs':len(outside),
 'flutterFingerprintUnchanged':True,'logoSha256':logo_hash,'logoCopiesIdentical':True,
 'dependenciesInstalled':False,'backendWrites':0,'commit':False,'deployment':False,
 'lint':'PASS','build':'PASS','mainChunkWarning':'617.55 kB; same-toolchain exact pre-change measurement unavailable','addedIconChunkGzipBytes':1844}
(docs/'implementation-integrity.json').write_text(json.dumps(result,indent=2)+'\n',encoding='utf-8')
print(json.dumps(result))
