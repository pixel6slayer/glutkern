"""A53 private export. Linux host, official 4.8 standard templates, no network."""
from pathlib import Path
import sys,os,subprocess,csv,tempfile,shutil,hashlib,zlib,stat
if not __debug__:raise SystemExit('Use python3 -B without optimization')
root=Path(__file__).resolve().parents[1]
def sha(p):
 with p.open('rb') as f:return hashlib.file_digest(f,'sha256').hexdigest()
def rows(p):
 with p.open() as f:return list(csv.DictReader(f,delimiter='\t'))
manifest=rows(root/'MANIFEST.tsv')
expected=set()
for r in manifest:
 p=root/r['path'];expected.add(p)
 assert p.resolve()==p and p.is_file() and p.stat().st_size==int(r['bytes']) and p.stat().st_mode==int(r['mode'],8),p
 assert sha(p)==r['sha256'] and f'{zlib.crc32(p.read_bytes()):08x}'==r['crc32'],p
assert {p for p in root.rglob('*') if p.is_file() and '.godot' not in p.parts}==expected|{root/'MANIFEST.tsv'}
templates=Path(os.environ.get('XDG_DATA_HOME',Path.home()/'.local/share'))/'godot/export_templates/4.8.stable'
for row in rows(root/'tools/templates.tsv'):
 p=templates/row['file'];assert sha(p)==row['sha256'],p
assert subprocess.check_output(['godot','--version'],text=True).strip()=='4.8.stable.official.6b1d9928d'
print('Manifest and templates verified',len(expected),flush=True)
if sys.argv[1:]==['--check']:sys.exit(0)
dest=Path(sys.argv[1]).resolve();assert not dest.is_relative_to(root);dest.mkdir(exist_ok=False)
packs=dest/'platforms'
with tempfile.TemporaryDirectory() as t:
 work=Path(t)
 for p in sorted(expected):
  rel=p.relative_to(root)
  if rel.parts[0] in ('game','web'):
   x=work/rel;x.parent.mkdir(parents=True,exist_ok=True);shutil.copyfile(p,x)
 cmd=['godot','--headless','--path',str(work/'game')]
 subprocess.run(cmd+['--import'],check=True)
 for key,preset,filename in [('linux','Linux x86_64','Glutkern.x86_64'),('windows','Windows x86_64','Glutkern.exe'),('mac','macOS Universal','Glutkern.zip'),('web','Web GL2','index.html')]:
  folder=packs/key;folder.mkdir(parents=True)
  subprocess.run(cmd+['--export-release',preset,str(folder/filename)],check=True)
 for p in (work/'web').iterdir():
  if p.suffix in ('.js','.css'):shutil.copyfile(p,packs/'web'/p.name)
 for n in ('ORIGINS.tsv','FRAMES.tsv'):shutil.copyfile(root/n,work/n)
 subprocess.run([sys.executable,'-IB',root/'tools/audit.py',work,packs,dest/'audit',templates],check=True)
 for folder in packs.iterdir():
  for n in ('GODOT-NOTICES.txt','README.md','THIRD_PARTY.md','FRAMES.tsv','ORIGINS.tsv'):shutil.copyfile(root/n,folder/n)
print('Private verification complete. Distribution remains on hold.')

