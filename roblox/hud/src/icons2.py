from kit import *
def icon(n,z,out=None,cols=30,con=1.1):
    im=Image.open(f'big/{n}.png').convert('RGBA');im=im.crop(im.getbbox());m=max(im.size);q=Image.new('RGBA',(m,m));q.paste(im,((m-im.width)//2,(m-im.height)//2))
    c=16;k=z-2;q=q.resize((k*c,k*c),Image.LANCZOS);a=np.array(q).astype(int);al=a[...,3]>127
    rgb=np.clip((a[...,:3]-120)*con+124,0,255).astype(np.uint8);px=rgb[al][::7]
    strip=Image.fromarray(px.reshape(1,-1,3)).quantize(cols,method=Image.MAXCOVERAGE if cols>40 else Image.MEDIANCUT,kmeans=3,dither=0);pal=np.array(strip.getpalette()[:cols*3]).reshape(-1,3)
    idx=np.array(Image.fromarray(rgb).quantize(palette=strip,dither=0));idx[~al]=255
    g=G(z,z);lum=pal@np.array([.3,.59,.11])
    for y in range(k):
        for x in range(k):
            cell=idx[y*c:(y+1)*c,x*c:(x+1)*c].ravel();on=cell[cell<255]
            if len(on)<c*c*.5:continue
            b=np.bincount(on,minlength=len(pal)).astype(float)[:len(pal)];b=b*np.where(lum<40,1.06,np.where(lum>225,1.12,1.))
            g.p(x+1,y+1,tuple(int(v) for v in pal[b.argmax()])+(255,))
    outline(g,H('#1a0a20'));save(g,out or n,8);return g
if __name__=='__main__':
    for n in('sword','bow','dice','roll','upgrade','castle','emote','helmet','armour','luck'):icon(n,38)
    icon('crown',44);icon('coin',34);icon('map',56);icon('heart',26)
    f=G(28,28)   # King Naraige: the face of the game's own portrait, unit by unit (3 pixels each)
    SK,S1,S2=H('#ffc792'),H('#e9ab76'),H('#ffdcb4')
    f.r(0,0,27,27,lambda x,y:VI[1] if (x+y)%6 and y<17 else VI[0])
    u=lambda x0,y0,x1,y1,c:f.r(round(2+x0*3),round(4+y0*3),round(2+x1*3)-1,round(4+y1*3)-1,c)
    u(0,0,8,8,SK);u(0,7.67,8,8,S1);u(7.67,1,8,8,S1);u(.33,2.3,.67,7,S2)
    u(1,3,3,4,H('#3a2419'));u(5,3,6,4,H('#3a2419'));u(6,2.3,7,4,H('#f59b7c'));u(6,5,7,7,H('#f59b7c'))
    u(1,4,2,5,H('#fffdf0'));u(2,4,3,5,H('#3a7a3d'));u(5,4,6,5,H('#3a7a3d'));u(6,4,7,5,H('#fffdf0'));u(2,4,2.34,4.34,H('#7cc46e'));u(5,4,5.34,4.34,H('#7cc46e'))
    u(3,5,5,6,H('#e0ab7d'));u(3,6,5,7,H('#955840'));u(3,6,5,6.34,H('#7a4331'))
    h1,h2,h3,h4=H('#3b2418'),H('#4d2f20'),H('#5f4433'),H('#2b1a12')
    u(-.33,-.67,2,1.67,h2);u(-.33,1,2,1.67,h1);u(0,1.67,2,2,S1);u(2,-.33,3,1,h1);u(2,1,3,1.34,S1);u(3,-1,6.34,1.34,h1);u(3,-1,4.6,0,h2);u(3,1.34,6,1.67,S1);u(6,-1,8.33,2.34,h2);u(6.6,-1,7.67,.34,h3);u(6,1,8.33,2.34,h1);u(6,2.34,8,2.67,S1);u(-.33,1.34,2,1.67,h4);u(3,1,6.34,1.34,h4);u(6,2,8.33,2.34,h4)
    save(f,'face',8)
    im=Image.new('RGB',(1500,760),(52,24,18));
    for i,n in enumerate(('sword','bow','roll','dice','upgrade','castle','emote','helmet','armour','luck','crown','coin','map','heart','face')):
        q=Image.open(f'pix/{n}.png').convert('RGBA');k=5 if n not in('map','face') else 4 if n=='map' else 7;q=q.resize((q.width*k,q.height*k),0);im.paste(q,(10+(i%7)*212,10+(i//7)*240),q)
    im.save('sheet.png')
