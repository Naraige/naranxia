import json,glob,os,sys,shutil
R='/tmp/claude-0/rpwt/roblox/'
OUT='/tmp/claude-0/merge/out/'
shutil.rmtree(OUT,ignore_errors=True); os.makedirs(OUT)
for f in glob.glob(R+'place/*.lua'): shutil.copy(f,OUT)
def fileof(name):
    m=[f for f in os.listdir(OUT) if f.split('.')[0]==name]
    return OUT+m[0] if m else None
ORDER=sys.argv[1].split(',')
# the integrator's own fixes (merge-wide, written against the merged text) always come last
if os.path.isdir(R+'patches/hd-integrator') and 'hd-integrator' not in ORDER: ORDER.append('hd-integrator')
skip=set(sys.argv[2].split(',')) if len(sys.argv)>2 and sys.argv[2] else set()
NEW={}
log=[]
# integrator rules: NNN-x-rebased.json replaces NNN-x.json (and overrides a skip of it);
# a patch whose "after" names a later agent of ORDER is held until that agent's patches are applied
def apply(ag,p,key):
    d=json.load(open(p))
    tag=' rebased' if p.endswith('-rebased.json') else ''
    if 'source' in d:
        name=d['script']; kind=d.get('kind','ModuleScript'); ext={'LocalScript':'client','Script':'server','ModuleScript':'module'}.get(kind,'module')
        fn=OUT+name+'.'+ext+'.lua'; open(fn,'w').write(d['source']); NEW[name]={'kind':kind,'parent':d.get('parent'),'file':os.path.basename(fn)}
        log.append('NEW  %s -> %s (%s in %s)%s'%(key,name,kind,d.get('parent'),tag)); return
    fn=fileof(d['script'])
    if not fn: log.append('NOFILE '+key+' '+d['script']); return
    s=open(fn).read(); bad=[]
    for i,e in enumerate(d['edits']):
        c=s.count(e['old'])
        if c!=1: bad.append((i,c)); continue
    if bad:
        log.append('FAIL %s edits %s'%(key,bad)); return
    for e in d['edits']: s=s.replace(e['old'],e['new'],1)
    open(fn,'w').write(s); log.append('OK   %s (%d)%s'%(key,len(d['edits']),tag))
DEFER={}
for ag in ORDER:
    for p in sorted(glob.glob(R+'patches/'+ag+'/*.json')):
        if p.endswith('-rebased.json'): continue
        key=ag+'/'+os.path.basename(p)
        rb=p[:-5]+'-rebased.json'
        if os.path.exists(rb): p=rb
        elif key in skip: log.append('SKIP '+key); continue
        aft=json.load(open(p)).get('after')
        if isinstance(aft,str) and aft in ORDER and ORDER.index(aft)>ORDER.index(ag):
            DEFER.setdefault(aft,[]).append((ag,p,key)); log.append('HOLD %s until after %s'%(key,aft)); continue
        apply(ag,p,key)
    for x in DEFER.pop(ag,[]): apply(*x)
json.dump(NEW,open(OUT+'NEW.json','w'),indent=1)
print('\n'.join(log))
