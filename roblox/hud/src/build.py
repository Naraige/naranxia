import re,os,base64,shutil
from icons import I,svg
b64=lambda p:base64.b64encode(open(p,'rb').read()).decode()
def button(m):
    a=m[1].split(':');i,ic,n=a[:3];off='off' in a[3:];key=a[-1] if len(a)>4 else ''
    return (f'<button class="t k{" off" if off else ""}" id="{i}" aria-label="{n}"><i class="i on">{svg(ic,full=ic in("helmet","armour","auto_roll","luck"))}</i>'
            +(f'<i class="i of">{svg(ic,off=True)}</i>' if ic in('helmet','armour','auto_roll','luck') else '')+f'<span class="tip">{n}</span>'+(f'<span class="key">{key}</span>' if key else '')+'</button>')
h=open('page.html').read()
h=re.sub(r'\{\{b:([^}]+)\}\}',button,h)
NAMES={'castle':'Castle','emotes':'Emotes','helmet':'Helmet','armour':'Armour','upgrade':'Upgrade','roll':'Roll','auto_roll':'Auto roll','luck':'Luck','crowns':'Crowns','crown':'Throne','health':'Health','place':'Place','night':'Night','day':'Day'}
sheet=''.join(f'<figure><div><i>{svg(n)}</i>'+(f'<i>{svg(n,True)}</i>' if I[n][1] else '')+f'</div><figcaption>{t}</figcaption></figure>' for n,t in NAMES.items())
h=h.replace('{{SHEET}}',sheet).replace('{{FONT}}',b64('fig/figtree-latin-wght-normal.woff2'))
h=h.replace('{{FACE}}','data:image/png;base64,'+b64('face.png')).replace('{{W1}}','data:image/png;base64,'+b64('w1.png')).replace('{{W2}}','data:image/png;base64,'+b64('w2.png'))
h=re.sub(r'\{\{([a-z_]+)(\+?)\}\}',lambda m:svg(m[1],full=bool(m[2])),h)
assert '{{' not in h,re.findall(r'\{\{[^}]*',h)[:3]
os.makedirs('site',exist_ok=True);open('site/index.html','w').write(h);shutil.copy('scene.jpg','site/scene.jpg');print(len(h)//1024,'KB')
