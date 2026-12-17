import json, struct, unittest
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
ASSETS=ROOT/'art_assets'
EXPECTED={'rabbit','cow','dog','cat','cottage','tree','apple','pear','orange','plant','crayon','toy','circle','square','triangle','puzzle','card','sofa','window','shelf','bed','bench','flowerbed','fence','basket','rug','cabinet','cabinet_door'}
def glb(path):
    data=path.read_bytes()
    magic,version,length=struct.unpack_from('<4sII',data)
    assert magic==b'glTF' and version==2 and length==len(data)
    n,kind=struct.unpack_from('<I4s',data,12)
    assert kind==b'JSON'
    return json.loads(data[20:20+n])
class ArtTests(unittest.TestCase):
    def test_art_library(self):
        self.assertEqual({p.stem for p in ASSETS.glob('*.glb')},EXPECTED)
        for name in EXPECTED:
            with self.subTest(asset=name):
                p=ASSETS/(name+'.glb')
                d=glb(p)
                self.assertTrue(d.get('meshes'))
                self.assertTrue(d.get('materials'))
                triangles=0
                for m in d['meshes']:
                    for prim in m['primitives']:
                        self.assertIn('POSITION',prim['attributes'])
                        self.assertIn('NORMAL',prim['attributes'])
                        self.assertIn('TEXCOORD_0',prim['attributes'])
                        triangles+=d['accessors'][prim['indices']]['count']//3 if 'indices' in prim else d['accessors'][prim['attributes']['POSITION']]['count']//3
                self.assertGreater(triangles,20)
                self.assertLess(triangles,30000)
                self.assertLess(p.stat().st_size,3*1024*1024)
    def test_rig_parts(self):
        for name in ('rabbit','dog','cat','cow'):
            names={n.get('name') for n in glb(ASSETS/(name+'.glb'))['nodes']}
            self.assertTrue({'Body','Head','Tail','EyeL','EyeR'}.issubset(names),name)

    def test_skin_and_animation(self):
        for name in ('rabbit','dog','cat','cow'):
            with self.subTest(asset=name):
                d=glb(ASSETS/(name+'.glb'))
                self.assertTrue(d.get('skins'),name)
                self.assertTrue(d.get('animations'),name)
                self.assertTrue(any('JOINTS_0' in p['attributes'] and 'WEIGHTS_0' in p['attributes'] for m in d['meshes'] for p in m['primitives']),name)
                self.assertTrue(any(len(s['joints'])>=2 for s in d['skins']))

    def test_v7_draw_budget_and_limbs(self):
        for name,limit in {'flowerbed':8,'cottage':15,'shelf':7,'fence':4}.items():
            d=glb(ASSETS/(name+'.glb'))
            self.assertLessEqual(sum(len(m['primitives']) for m in d['meshes']),limit,name)
        for name in ('rabbit','dog','cat','cow'):
            d=glb(ASSETS/(name+'.glb'))
            self.assertTrue(any(len(s['joints'])>=6 for s in d['skins']),name)
            nodes={n.get('name') for n in d['nodes']}
            self.assertTrue({'ArmL','ArmR','FootL','FootR'}.issubset(nodes),name)
