"""Downloads CC0 textures, skies and props from Poly Haven and ambientCG."""
import json,os,subprocess,sys,zipfile,io
from concurrent.futures import ThreadPoolExecutor
OUT=sys.argv[1]; UA='game-asset-fetch/1.0'
def get(u,p=None):
    if p:
        if os.path.exists(p) and os.path.getsize(p)>0: return
        os.makedirs(os.path.dirname(p),exist_ok=True)
        subprocess.run(['curl','-sL','--retry','3','-A',UA,'-o',p,u],check=True)
    else: return subprocess.run(['curl','-sL','--retry','3','-A',UA,u],capture_output=True,check=True).stdout
TEX2=['asphalt_02','concrete_pavers_02','concrete_floor_worn_001','cobblestone_floor_08','wood_textured_concrete']
TEX1=['clean_asphalt','floor_pavement','yellow_brick','brown_brick_02','red_brick_03','dark_brick_wall','white_sandstone_bricks_03','concrete_wall_008','concrete_layers_02','plastered_wall_04','grey_roof_01','corrugated_iron_02','plywood','bark_platanus','sparse_grass','metal_plate_02']
HDR=['kloofendal_48d_partly_cloudy_puresky','overcast_soil_puresky','kloppenheim_06_puresky','evening_road_01_puresky','qwantani_night_puresky']
MOD=['modular_street_seating','metal_trash_can','utility_box_01','concrete_road_barrier','planter_box_01','outdoor_table_chair_set_01','cardboard_box_01','shrub_01','boombox','trashbag','plastic_crate_01']
jobs=[]
for ids,res in((TEX2,'2k'),(TEX1,'1k')):
    for i in ids: jobs.append(('t',i,res))
jobs+=[('h',i,'2k') for i in HDR]+[('m',i,'1k') for i in MOD]+[('a',i,'1K') for i in ('GraffitiSet001','LeafSet024','LeafSet017','AsphaltDamageSet001')]
def run(j):
    k,i,res=j
    try:
        if k=='a':
            d=f'{OUT}/tex/{i}'
            if os.path.exists(d): return
            z=zipfile.ZipFile(io.BytesIO(get(f'https://ambientcg.com/get?file={i}_{res}-JPG.zip')))
            os.makedirs(d)
            for n in z.namelist():
                if n.lower().endswith(('.jpg','.png')) and '/' not in n and 'NormalDX' not in n and 'Displacement' not in n: open(f'{d}/{n}','wb').write(z.read(n))
            return
        f=json.loads(get(f'https://api.polyhaven.com/files/{i}'))
        if k=='t':
            for m,s in(('Diffuse','d'),('nor_gl','n'),('arm','arm')):
                if m in f: get(f[m][res]['jpg']['url'],f'{OUT}/tex/{i}_{s}.jpg')
                else: print('missing',i,m)
        elif k=='h': get(f['hdri'][res]['hdr']['url'],f'{OUT}/hdri/{i}.hdr')
        else:
            g=f['gltf'][res]['gltf']; get(g['url'],f'{OUT}/props/{i}/{i}.gltf')
            for p,v in g['include'].items(): get(v['url'],f'{OUT}/props/{i}/{p}')
    except Exception as e: print('FAIL',j,e)
with ThreadPoolExecutor(6) as ex: list(ex.map(run,jobs))
get('https://github.com/google/fonts/raw/main/ofl/barlowcondensed/BarlowCondensed-SemiBold.ttf',f'{OUT}/fonts/BarlowCondensed-SemiBold.ttf')
get('https://github.com/google/fonts/raw/main/ofl/barlowcondensed/BarlowCondensed-Medium.ttf',f'{OUT}/fonts/BarlowCondensed-Medium.ttf')
get('https://github.com/google/fonts/raw/main/ofl/permanentmarker/PermanentMarker-Regular.ttf',f'{OUT}/fonts/marker.ttf')
