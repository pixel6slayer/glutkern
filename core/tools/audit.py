"""A53 per-member audit for the four private exports. Operate only on trusted local build results."""
from pathlib import Path
import csv,sys,hashlib,struct,zipfile,plistlib,json,re,zlib
sys.path.insert(0,str(Path(__file__).resolve().parent))
from packread import pck
if not __debug__:raise SystemExit("Run without -O")
src,packs,dest,templates=map(Path,sys.argv[1:5])
src=src.resolve()
game=src/'game';dest.mkdir(parents=True,exist_ok=True)
def digest(b):return hashlib.sha256(b).hexdigest()
def rec(b):return [str(len(b)),digest(b),f'{zlib.crc32(b):08x}']
def table(name,head,rows):
 (dest/name).write_text('\t'.join(head.split())+'\n'+''.join('\t'.join(r)+'\n' for r in rows))
def read(p):return list(csv.DictReader(p.open(),delimiter='\t'))
def checkpath(p,b):
 assert not any(token in b for token in [b'/' + b'workspace/', b'/' + b'home/', b'/' + b'Users/',b'lib' + b'file_',b'file_' + b'0000',b'/private/var/',b'C:\\Users\\']),p
 assert not re.search(r'(^|/)(\.git|actors41\.dat|score\.gd)|\.(wad|pk3|og[ga]|mp3|wav|mus|mid[i]?|ttf|woff|otf|log|bak)$',p,re.I),p
files={p.relative_to(game).as_posix():p for p in game.rglob('*') if p.is_file() and '.godot' not in p.parts}
orig={r['path']:r for r in read(src/'ORIGINS.tsv')}
raw={k:v.read_bytes() for k,v in files.items() if not k.endswith(('.uid','.import')) and k!='export_presets.cfg'}
assert len(raw)==351
for k,p in files.items():
 checkpath(k,p.read_bytes())
 assert digest(p.read_bytes())==orig['game/'+k]['sha256'],k
art=raw['third_party/hab4n/sprites.gks']
assert digest(art)=='0f9f57f8af433a41311b98518c83b5d99ac3cac7133f4bbfe8f00264ad57ce06'
idx,blob=art.split(b'\n',1);idx=json.loads(idx)
rows=read(src/'FRAMES.tsv');end=0
assert len(rows)==len(idx)==808
for row in rows:
 k=row['frame'];p=Path(row['source'])
 assert p.parts[0]=='sprites' and p.parts[1] in 'doomhunter marauder whiplash prowler gargoyle mechazombie'.split()
 assert k==p.stem and k[:4] in ['MARA','HUN1','HUN2','HUNT','WHIP','PROW','WARP','GRGL','MEZB']
 off,n,x,y=idx[k]
 assert [off,n,x,y]==list(map(int,[row[f] for f in ('offset','length','pivot_x','pivot_y')]))
 slab=blob[off:off+n]
 assert off==end and slab.startswith(b'\x89PNG\r\n\x1a\n') and rec(slab)==[str(n),row['sha256'],row['crc32']]
 end+=n
assert end==len(blob)
linux=packs/'linux';win=packs/'windows';mac=packs/'mac';web=packs/'web'
for d,expect in [(linux,{'Glutkern.x86_64','Glutkern.pck'}),(win,{'Glutkern.exe','Glutkern.pck'}),(mac,{'Glutkern.zip'}),(web,{'index.'+e for e in ('html','js','pck','wasm','png','audio.worklet.js','audio.position.worklet.js')}|{p.name for p in (src/'web').glob('*') if p.suffix in ('.js','.css')})]:
 assert {p.name for p in d.iterdir()}==expect,d
native=(linux/'Glutkern.x86_64').read_bytes();pe=(win/'Glutkern.exe').read_bytes()
assert native[:6]==b'\x7fELF\x02\x01' and struct.unpack_from('<H',native,18)[0]==62
assert native==(templates/'linux_release.x86_64').read_bytes()
start=struct.unpack_from('<I',pe,60)[0]
assert pe[:2]==b'MZ' and pe[start:start+6]==b'PE\0\0\x64\x86' and pe==(templates/'windows_release_x86_64.exe').read_bytes()
runtimes={'linux/Glutkern.x86_64':'Godot 4.8 official Linux ELF x64','windows/Glutkern.exe':'Godot 4.8 official PE x64'}
payloads={'linux':(linux/'Glutkern.pck').read_bytes(),'windows':(win/'Glutkern.pck').read_bytes(),'web':(web/'index.pck').read_bytes()}
outer=[]
with zipfile.ZipFile(mac/'Glutkern.zip') as z:
 assert z.testzip() is None
 name='Glutkern · Kernspiel-Test 7.1'
 root=name+'.app/Contents/'
 expected={'MacOS/'+name:'Godot 4.8 universal, ad hoc','Resources/'+name+'.pck':'PCK inventory below','Resources/PrivacyInfo.xcprivacy':'Godot 4.8 template','Resources/icon.icns':'Godot export icon','Info.plist':'Godot metadata','PkgInfo':'Godot metadata','_CodeSignature/CodeResources':'Godot ad hoc seals'}
 assert {root+k for k in expected}==set(z.namelist()) and len(z.namelist())==7
 for k,what in expected.items():
  b=z.read(root+k);outer.append(['mac/'+root+k,oct(z.getinfo(root+k).external_attr>>16),*rec(b),what])
 assert plistlib.loads(z.read(root+'Info.plist'))['CFBundleIdentifier']=='local.glutkern.core71'
 b=z.read(root+'MacOS/'+name)
 assert struct.unpack_from('>2I',b)==(0xcafebabe,2)
 cpus=set()
 for i in range(2):
  cpu,sub,off,sz,align=struct.unpack_from('>5I',b,8+i*20)
  assert sz and off+sz<=len(b) and struct.unpack_from('<2I',b,off)==(0xfeedfacf,cpu)
  cpus.add(cpu)
 assert cpus=={0x100000c,0x1000007}
 payloads['mac']=z.read(root+'Resources/'+name+'.pck')
html=(web/'index.html').read_text()
cfg=json.loads(re.search('const config = (.+);',html)[1])
assert cfg['executable']=='index' and cfg['fileSizes']=={n:(web/n).stat().st_size for n in ('index.pck','index.wasm')}
assert 'engine.bin' not in html and "engine.preloadFile(file,'/glut-user.wad')" in html and '<html lang="en">' in html
with zipfile.ZipFile(templates/'web_nothreads_release.zip') as z:
 for ext in ('.js','.wasm','.audio.worklet.js','.audio.position.worklet.js'):
  assert z.read('godot'+ext)==(web/('index'+ext)).read_bytes()
  runtimes['web/index'+ext]='Godot 4.8 official web_nothreads runtime'
for file in (src/'web').iterdir():
 if file.suffix!='.html':
  assert file.read_bytes()==(web/file.name).read_bytes()
  runtimes['web/'+file.name]='Glutkern I63 web helper / see ORIGINS'
assert digest((web/'index.png').read_bytes())=='3cb4495c0b98dfbe4b663cbf2b6836473572339beb66d902367893162a70be0e'
runtimes.update({'web/index.png':'Godot default splash, identical A49','web/index.html':'A52 shell + A53 local loader / Godot export','mac/Glutkern.zip':'Godot app, inner inventory above'})
for p in sorted(packs.glob('*/*')):
 n=p.relative_to(packs).as_posix()
 outer.append([n,oct(p.stat().st_mode),*rec(p.read_bytes()),'PCK inventory' if n.endswith('.pck') else runtimes[n]])
table('RUNTIME.tsv','path mode size sha256 crc32 origin',outer)
results=[];first=None
for target,rawpack in payloads.items():
 a=pck(rawpack);mapped={};paths={}
 def register(k,parent,kind):
  assert k in a and k not in mapped,k
  b=a[k];checkpath(k,b);mapped[k]=parent
  results.append([target,k,*rec(b),kind,parent,orig['game/'+parent]['review']])
 for k,b in sorted(raw.items()):
  if k=='project.godot':
   assert a['project.binary'].startswith(b'ECFG') and b'res://hangar.tscn' in a['project.binary']
   register('project.binary',k,'Godot settings')
   for p in ['.godot/global_script_class_cache.cfg','.godot/uid_cache.bin']:register(p,k,'Godot index')
  elif k.endswith(('.tres','.tscn')):
   remap=k+'.remap';s=a[remap].decode().strip('\0').strip()
   n=re.fullmatch(r'\[remap\]\s+path="res://(\.godot/exported/\d+/export-[a-f0-9]{32}-'+Path(k).stem+r'\.(?:scn|res))"',s)[1]
   register(remap,k,'Godot remap');register(n,k,'Godot scene or font variation')
   assert a[n].startswith(b'RSRC') and (k!='hangar.tscn' or b'res://hangar.gd' in a[n])
  elif k.endswith('.png'):
   imp=k+'.import';meta=a[imp].decode().strip('\0').strip()
   assert meta==files[imp].read_text().split('[deps]')[0].strip(),imp
   n=re.search('path="res://([^"]+)"',meta)[1]
   assert n.startswith('.godot/imported/'+Path(k).name+'-') and n.endswith('.ctex')
   if (game/n).exists():assert a[n]==(game/n).read_bytes()
   register(n,k,'Godot texture');register(imp,k,'Godot remap')
   if k=='mark.png':
    assert a[k]==b
    register(k,k,'project icon')
  else:
   assert a[k]==b,k
   register(k,k,'verbatim')
 assert len(mapped)==460 and set(mapped)==set(a) and set(mapped.values())==set(raw)
 if first is None:first=a
 assert all(first.get(k)==b or k.endswith('-hangar.scn') for k,b in a.items())
 print(target,len(a),digest(rawpack),sum(first.get(k)!=b for k,b in a.items()),'members differ vs linux')
table('PCK.tsv','platform member size sha256 crc32 type source review',results)
print('Verified 4 x 460 PCK records, 808 selected frames, executable architectures and isolated web runtime')

