from PIL import Image, ImageDraw, ImageFont, ImageFilter
F='/home/user/tonde_mobile/assets/fonts/'
G='/tmp/shots/goldens/'
OUT='/home/user/tonde_mobile/docs/images/'
def font(n,s): return ImageFont.truetype(F+n,s)
W,H=1800,1600
PH=1130; PW=int(780*PH/1688)
BLUE=(37,99,235); INK=(17,24,39); MUTED=(100,110,125)

def bg():
    im=Image.new('RGB',(W,H))
    top=(244,246,252); bot=(226,233,250)
    d=ImageDraw.Draw(im)
    for y in range(H):
        t=y/H; d.line([(0,y),(W,y)],fill=tuple(int(top[i]+(bot[i]-top[i])*t) for i in range(3)))
    return im

def phone(path):
    shot=Image.open(G+path).convert('RGB').resize((PW,PH),Image.LANCZOS)
    b=16; r=58
    fw,fh=PW+2*b,PH+2*b
    frame=Image.new('RGBA',(fw,fh),(0,0,0,0))
    d=ImageDraw.Draw(frame)
    d.rounded_rectangle([0,0,fw-1,fh-1],r,fill=(20,22,28,255))
    mask=Image.new('L',(PW,PH),0)
    ImageDraw.Draw(mask).rounded_rectangle([0,0,PW-1,PH-1],r-b,fill=255)
    frame.paste(shot,(b,b),mask)
    return frame

def shadow(im,frame,x,y):
    s=Image.new('RGBA',im.size,(0,0,0,0))
    ImageDraw.Draw(s).rounded_rectangle([x+10,y+30,x+frame.width-10,y+frame.height+20],60,fill=(30,40,80,70))
    s=s.filter(ImageFilter.GaussianBlur(28))
    im.alpha_composite(s)
    im.alpha_composite(frame,(x,y))

def pill(d,cx,y,text,color):
    f=font('Inter-SemiBold.ttf',30)
    tw=d.textlength(text,font=f)
    d.rounded_rectangle([cx-tw/2-30,y,cx+tw/2+30,y+60],30,fill=color)
    d.text((cx,y+30),text,font=f,fill='white',anchor='mm')

def arrow(d,cx,cy,label):
    d.ellipse([cx-46,cy-46,cx+46,cy+46],fill=BLUE)
    d.line([(cx-20,cy),(cx+16,cy)],fill='white',width=8)
    d.polygon([(cx+24,cy),(cx+6,cy-16),(cx+6,cy+16)],fill='white')
    f=font('Inter-Medium.ttf',26)
    y=cy+76
    for line in label:
        d.text((cx,y),line,font=f,fill=MUTED,anchor='mm'); y+=36

def compose(name,title,subtitle,left,right,trans):
    im=bg().convert('RGBA')
    d=ImageDraw.Draw(im)
    d.text((90,70),'TONDE',font=font('Inter-Bold.ttf',30),fill=BLUE)
    d.text((90,112),title,font=font('InterDisplay-Bold.ttf',62),fill=INK)
    d.text((90,196),subtitle,font=font('Inter-Regular.ttf',32),fill=MUTED)
    fl,fr=phone(left[0]),phone(right[0])
    gap=W-2*fl.width
    xl=int(W/2-fl.width-150); xr=int(W/2+150); y=280
    shadow(im,fl,xl,y); shadow(im,fr,xr,y)
    d=ImageDraw.Draw(im)
    for (lbl,col),x,f in ((left[1:],xl,fl),(right[1:],xr,fr)):
        pill(d,x+f.width/2,y+f.height+40,lbl,col)
    arrow(d,W//2,y+f.height//2,trans)
    im.convert('RGB').save(OUT+name,optimize=True)
    print(name)

RED=(220,38,38); ORANGE=(194,120,3); GREEN=(22,140,90); ROSE=(204,70,110)
compose('01-absent-puis-rappele.png','Absent, puis rappelé : l’appel arrive',
  'L’agent rappelle depuis son guichet, le téléphone sonne et passe en plein écran.',
  ('22_home_absent.png','1  ·  Marqué absent',ROSE),('13_called.png','2  ·  Rappelé au guichet',BLUE),
  ['Rappel','au guichet'])
compose('02-file-puis-prochain.png','Dans la file, puis le prochain',
  'L’état exact du ticket, mis à jour en direct, avec une notification à chaque étape.',
  ('04_home_ticket.png','1  ·  3 personnes devant',ORANGE),('23_home_next.png','2  ·  Vous êtes le prochain',RED),
  ['Le guichet','avance'])
compose('03-appele-puis-au-guichet.png','Appelé, puis pris en charge',
  'Une fois appelé, plus jamais « Bientôt votre tour » : le ticket dit ce qui se passe.',
  ('13_called.png','1  ·  C’est votre tour',BLUE),('21_pass_in_service.png','2  ·  Au guichet',GREEN),
  ['L’agent','commence'])
compose('04-clair-et-sombre.png','Clair ou sombre, le même ticket',
  'L’application suit le thème du téléphone, sans rien perdre en lisibilité.',
  ('04_home_ticket.png','Thème clair',BLUE),('17_home_dark.png','Thème sombre',INK),
  ['Thème du','téléphone'])
