"""Line icons in the manner of the default Roblox menu: 24 by 24, one stroke of 1.7, round ends, white. Each has a full version
(the menu fills the icon of what is switched on). In the game the built-in Roblox icon wins when there is one."""
SW=1.7
def s(d):return f'<path d="{d}"/>'
def dot(x,y,r=1.35):return f'<circle cx="{x}" cy="{y}" r="{r}" fill="currentColor" stroke="none"/>'
def ring(x,y,r):return f'<circle cx="{x}" cy="{y}" r="{r}"/>'
CASTLE="M3.5 20.5v-15h2.2v2.2h2.1V5.500H10v5.200h4V5.500h2.200v2.200h2.100V5.500h2.200v15z"
HELM="M5 10.6a7 7 0 0 1 14 0v5.600l-3.300 4.300H8.300L5 16.200z"
ARM="M8.300 3.600 3.700 5.900l1.200 5.700 1.900-.6v8.300c0 .7.5 1.200 1.200 1.200h8c.7 0 1.200-.5 1.200-1.200V11l1.900.6 1.200-5.700-4.600-2.300c-.5 1.800-1.900 2.800-3.700 2.800s-3.200-1-3.700-2.800z"
CROWN="M4.900 15.400 3.400 7.200l4.900 3.200L12 5.200l3.700 5.200 4.900-3.200-1.500 8.200z"
LEAF="M6.300 17.700C2.900 10.300 8.600 4.100 19.900 4.100c0 11.300-6.200 17-13.600 13.600z"
PIN="M12 21c-.3 0-7-5.400-7-11a7 7 0 0 1 14 0c0 5.600-6.700 11-7 11z"
HEART="M12 20.300c-.4 0-8.700-4.900-8.700-11A4.800 4.800 0 0 1 12 6.300a4.800 4.800 0 0 1 8.700 3c0 6.100-8.300 11-8.700 11z"
MOON="M20 14.300A8.400 8.400 0 0 1 9.700 4 8.400 8.400 0 1 0 20 14.300z"
DIE='<rect x="3.800" y="3.800" width="16.400" height="16.400" rx="3.600"/>'
PIPS=dot(8.3,8.3)+dot(15.7,8.3)+dot(12,12)+dot(8.3,15.7)+dot(15.7,15.7)
SYNC="M19.900 10.400A8.100 8.100 0 0 0 5.700 6.900L3.900 8.800M3.900 4.300v4.500h4.500M4.100 13.600a8.100 8.100 0 0 0 14.200 3.500l1.800-1.900M20.100 19.700v-4.500h-4.500"
I={
'castle':(s(CASTLE)+s("M9.700 20.500v-3.200a2.300 2.300 0 0 1 4.600 0v3.200"),(s(CASTLE),"M9.700 21.800v-4.500a2.300 2.300 0 0 1 4.600 0v4.500z")),
'emotes':(ring(12,12,8.7)+s("M9 9.100v1.500M15 9.100v1.500M7.900 14.100c.9 1.500 2.300 2.300 4.100 2.300s3.200-.8 4.100-2.300"),(ring(12,12,8.7),"M9 9.100v1.500M15 9.100v1.500M7.900 14.100c.9 1.500 2.300 2.300 4.100 2.300s3.200-.8 4.100-2.300")),
'helmet':(s(HELM)+s("M12 3.600V8M5 11.900h5.200v4.300M19 11.900h-5.200v4.300"),(s(HELM),"M12 2V8M7.600 11.900h2.600v4.300M16.400 11.900h-2.600v4.300")),
'armour':(s(ARM)+s("M6.800 10.900 12 14.100l5.200-3.200M6.800 17.100h10.400"),(s(ARM),"M5.500 10.100 12 14.100l6.500-4M5.500 17.100h13")),
'upgrade':(s("M12 20V4.600M5.400 11.200 12 4.600l6.600 6.600"),None),
'roll':(DIE+PIPS,(DIE,PIPS)),
'auto_roll':(s(SYNC)+'<rect x="9.300" y="9.700" width="5.400" height="5.400" rx="1.300" fill="currentColor" stroke="none"/>',None),
'luck':(s(LEAF)+s("M3.900 20.100 13.700 10.300"),(s(LEAF)+s("M3.900 20.100 7 17"),"M6.300 17.700 13.700 10.300")),
'crown':(s(CROWN)+s("M5.100 19h13.800"),(s(CROWN)+s("M5.100 19h13.800"),None)),
'crowns':(ring(12,12,8.7)+'<path d="M8.300 15V9.700l2.200 1.700L12 8.700l1.500 2.700 2.200-1.700V15z" fill="currentColor" stroke-width="1"/>',(ring(12,12,8.7),"M8.300 15V9.700l2.200 1.700L12 8.700l1.500 2.700 2.200-1.700V15z")),
'night':(s(MOON),(s(MOON),None)),
'day':(ring(12,12,3.8)+s("M12 3v1.600M12 19.400V21M3 12h1.600M19.400 12H21M5.600 5.600l1.200 1.200M17.200 17.200l1.200 1.200M5.600 18.400l1.200-1.200M17.200 6.800l1.200-1.200"),None),
'place':(s(PIN)+ring(12,10,2.4),(s(PIN),None)),
'health':(s(HEART),(s(HEART),None)),
'menu':(s("M4 7h16M4 12h16M4 17h16"),None),
'chat':(s("M3.800 5h16.400v11h-5.300L12 18.900 9.100 16H3.800zM8.300 9h7.400M10 12.200h4"),None)}
_n=[0]
def svg(name,full=False,off=False,size=None,color='currentColor'):
    """full: what is switched on; off: what is hidden, struck through as the menu does for the microphone"""
    o,f=I[name];_n[0]+=1;a=f'fill="none" stroke="{color}" stroke-width="{SW}" stroke-linecap="round" stroke-linejoin="round"';d='';body=o
    if full and f:
        shape,cut=f;body=f'<g fill="{color}">{shape}</g>'
        if cut:
            c=cut.replace('currentColor','#000') if cut.startswith('<') else f'<path d="{cut}"'+(' fill="#000"/>' if cut.endswith('z') else '/>')
            d+=f'<mask id="f{_n[0]}"><path d="M0 0h24v24H0z" fill="#fff" stroke="none"/><g stroke="#000">{c}</g></mask>';body=f'<g mask="url(#f{_n[0]})">{body}</g>'
    if off:
        d+=f'<mask id="o{_n[0]}"><path d="M-2 -2h28v28H-2z" fill="#fff" stroke="none"/><path d="M4.500 2.100 21.900 19.500" stroke="#000" stroke-width="2.600"/></mask>';body=f'<g mask="url(#o{_n[0]})">{body}</g><path d="M3 3l18 18"/>'
    z=f' width="{size}" height="{size}"' if size else ''
    return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"{z} {a} aria-hidden="true">{("<defs>"+d+"</defs>") if d else ""}{body.replace("currentColor",color)}</svg>'
if __name__=='__main__':
    h='<body style="margin:0;background:#121215;color:#f7f7f8;display:grid;grid-template-columns:repeat(8,112px);gap:8px;padding:12px;width:960px">'
    for n in I:
        h+=f'<div style="text-align:center;font:12px sans-serif">{svg(n,size=72)}<br>{n}</div>'
    for n in I:
        if I[n][1]:h+=f'<div style="text-align:center;font:12px sans-serif">{svg(n,True,size=72)}<br>{n} on</div>'
    for n in('helmet','armour','luck','auto_roll'):h+=f'<div style="text-align:center;font:12px sans-serif">{svg(n,off=True,size=72)}<br>{n} off</div>'
    open('ic/index.html','w').write(h)
