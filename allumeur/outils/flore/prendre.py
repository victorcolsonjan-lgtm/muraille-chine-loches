import json,os,subprocess,sys
T='/tmp/claude-0/s/517158618011/scratchpad/flore/'
from concurrent.futures import ThreadPoolExecutor as X
J=[]
def aj(url,dst):
    os.makedirs(os.path.dirname(dst),exist_ok=True); J.append((url,dst))
for a in ('grass_medium_01','fern_02','shrub_01','periwinkle_plant'):
    d=json.load(open(T+a+'.json')); g=d['gltf']['1k']['gltf']; aj(g['url'],T+a+'/m.gltf')
    for k,v in g['include'].items(): aj(v['url'],T+a+'/'+k)
    for q in ('Alpha','opacity'):
        if q in d: f=d[q]['1k']; e='png' if 'png' in f else 'jpg'; aj(f[e]['url'],T+a+'/alpha.'+e)
for a in ('island_tree_01','tree_small_02'):
    d=json.load(open(T+a+'.json'))
    print(a,[k for k in d])
    for k in d:
        if k in('leaves_alpha','leaves_diff','leaves_nor_gl','Diffuse','nor_gl'): f=d[k]['1k']; e='png' if k=='leaves_alpha' and 'png' in f else 'jpg'; aj(f[e]['url'],T+a+'/'+k+'.'+e)
def go(j):
    r=subprocess.run(['curl','-sS','-f','-m','50','-A','texture-fetch','-o',j[1],j[0]],capture_output=True,text=True); return r.returncode and (j[1],r.stderr[:150])
with X(8) as x: print([r for r in x.map(go,J) if r])
for a in ('grass_medium_01','fern_02','shrub_01','periwinkle_plant'):
    g=json.load(open(T+a+'/m.gltf')); ac=g['accessors']; print(a,'mat',[(m['name'],m.get('alphaMode')) for m in g['materials']])
    for n in g['nodes']:
        if 'mesh' in n: print('  ',n['name'],[(ac[p['indices']]['count']//3,[round(v,2) for v in ac[p['attributes']['POSITION']]['max']]) for p in g['meshes'][n['mesh']]['primitives']])
