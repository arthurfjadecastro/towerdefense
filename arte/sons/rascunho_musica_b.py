"""Rascunho da opção B da música (tambores de guerra), à espera da escolha do John. Uso: python3 rascunho_musica_b.py (grava opcao_b.wav na pasta atual)."""
import gerar_sons as g,numpy as np,wave
from gerar_sons import *
g.BATIDA=60/136
por=g.por
RAIZ=[0,0,3,5,0,0,-2,0]; PONTE=[8,10,12,12,8,10,7,7]
MAIOR={0:0,3:1,5:1,-2:1,8:1,10:1,12:0,7:1}
RIFF=[(0,.5,12),(.5,.25,12),(.75,.25,12),(1,.5,15),(1.5,.5,12),(2,.5,17),(2.5,.5,15),(3,1,14)]
CANTO=[(0,2,24),(2,1,22),(3,1,21),(4,3,19),(7,1,21),(8,2,22),(10,1,21),(11,1,19),(12,2,21),(14,2,17),(16,2,24),(18,1,26),(19,1,27),(20,3,24),(23,1,22),(24,2,22),(26,1,21),(27,1,17),(28,4,19)]
n=int(round(32*4*g.BATIDA*TAXA)); corda,sopro,met,pele,fundo=(np.zeros(n) for _ in range(5))
bumbo,tom,caixa=tambor(80,.4,1.1),.8*tambor(140,.25),.55*tambor(250,.14); u=tempo(.07);p=chiado(u,5000,12000)*np.exp(-u*60)
for c in range(32):
    s=c//8; r=(PONTE if s==2 else RAIZ)[c%8]; ac=(r,r+(4 if MAIOR[r] else 3),r+7)
    for k in range(8): por(fundo,c*4+k*.5,lira(nota(r)),.9 if k%2==0 else .6); por(pele,c*4+k*.5,p,.2)
    for k in (0,.75,1.5,2,3): por(pele,c*4+k,bumbo,1 if k in(0,2) else .7)
    for k in (1,2.5,3,3.5): por(pele,c*4+k,tom,.8)
    if s>0:
        for k in (1,3): por(pele,c*4+k,caixa,.9)
    if c%8==7:
        for k in range(8): por(pele,c*4+2+k*.25,tom,.4+.08*k)
    sobe=r-12 if s==2 else r
    for q,d,x in RIFF:
        x={15:16}.get(x,x) if MAIOR[r] else x
        por(corda,c*4+q,lira(nota(x+sobe)),.8)
    for k,d in ((0,.7),(1.5,.4),(2.5,.9)):
        for x in ac: por(met,c*4+k,g.metais(nota(x-(12 if s==2 else 0)),d*g.BATIDA),.3 if s else .16)
for s in (1,3):
    for q,d,x in CANTO:
        por(met,s*32+q,g.metais(nota(x-12),d*g.BATIDA*.95),.5)
        if s==3: por(sopro,s*32+q,g.flauta(nota(x),d*g.BATIDA*.95),.35)
seco=.4*corda+.4*sopro+.5*met+.62*pele+.45*fundo; m=.25*corda+.35*sopro+.35*met+.15*pele
l=seco+.32*g.sala(m); l=np.tanh(l/abs(l).max()*1.4); l=l/abs(l).max()*.85
w=wave.open('opcao_b.wav','wb');w.setparams((1,2,TAXA,0,'NONE',''));w.writeframes((l*32767).astype('<i2').tobytes())
