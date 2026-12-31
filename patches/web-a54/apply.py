"""Run from a fresh pair of unpacked A53 trees (Source/ and Web/)."""
import csv,hashlib,json,sys,subprocess
from pathlib import Path
q=Path(__file__).resolve().parent
reverse=sys.argv[1:]==['--reverse']
if sys.argv[1:] and not reverse:raise SystemExit('Use --reverse or no arguments')
rows=list(csv.DictReader((q/'before-after.tsv').open(),delimiter='\t'))
def check(after):
 for row in rows:
  p=Path(row['path'])
  if p.is_symlink() or p.stat().st_mode!=int(row['mode'],8) or hashlib.sha256(p.read_bytes()).hexdigest()!=row[('after' if after else 'before')+'_sha256']:raise SystemExit('Unexpected file '+str(p))
check(reverse)
cmd=['patch','-p1','--batch','--fuzz=0','--no-backup-if-mismatch','-i',str(q/'web.patch')]
if reverse:cmd.append('-R')
subprocess.run(cmd+['--dry-run'],check=True)
d=json.loads((q/'runtime.json').read_text())
p=Path('Web/index.js');b=p.read_bytes();i=d['offset']
u,v=d['old'].encode(),d['new'].encode()
if reverse:u,v=v,u
if b[i:i+len(u)]!=u:raise SystemExit('Unexpected runtime')
subprocess.run(cmd,check=True)
p.write_bytes(b[:i]+v+b[i+len(u):])
check(not reverse)
print('Verified',len(rows),'files')
