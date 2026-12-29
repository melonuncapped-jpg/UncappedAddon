# makes UncappedAddon/ParseList.lua from tools/parses.txt (one code per line, newest first, made with the button on uncapped.win)
import os
d=os.path.dirname(os.path.abspath(__file__)); L=[l.strip() for l in open(d+'/parses.txt',encoding='utf-8') if l.strip()]
for l in L:
    body,s=l.rsplit('~',1); x=7
    for b in body.encode(): x=(x*31+b)%1000003
    assert x==int(s),(x,s,l[:60])
open(d+'/../UncappedAddon/ParseList.lua','w',encoding='utf-8').write('-- Parses of our guild raids that come with this version. Made by tools/parses2lua.py\nlocal _, T = ...\nT.shippedParse = [['+'@@@'.join(L)+']]\n'); print(len(L),'nights ok')
