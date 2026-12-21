import re
ALPHA='ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/'
DEC={c:i for i,c in enumerate(ALPHA)}
def load(path):
    t=open(path,encoding='utf-8').read()
    zones={}
    for m in re.finditer(r'Z\[(\d+)\]=\{name="([^"]*)",status="(\w+)"(.*?)rows=\{\n(.*?)\n?\}\}',t,re.S):
        mid,name,status,meta,rows=m.groups()
        if status not in('complete','partial'): continue
        kv=dict(re.findall(r'(\w+)=([0-9.]+)',meta))
        w,h=int(kv['w']),int(kv['h'])
        rl=re.findall(r'"([^"]*)"',rows)
        zones[int(mid)]=dict(name=name,status=status,w=w,h=h,wy=float(kv['widthYards']),hy=float(kv['heightYards']),rows=rl)
    return zones
def bits(row,w):
    out=bytearray(w)
    for i,c in enumerate(row[:(w+5)//6]):
        v=DEC.get(c,0)
        for b in range(6):
            x=i*6+b
            if x<w: out[x]=(v>>(5-b))&1
    return out
