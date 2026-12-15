import json, pathlib, unittest, wave
ROOT=pathlib.Path(__file__).resolve().parents[1]
class ContentTest(unittest.TestCase):
 def test_eight_distinct_zones(self):
  d=json.loads((ROOT/'game.json').read_text()); self.assertEqual(len(d['zones']),8); self.assertEqual(len({z['id'] for z in d['zones']}),8)
 def test_questions_have_one_correct_choice_and_assets(self):
  d=json.loads((ROOT/'game.json').read_text())
  for z in d['zones']:
   self.assertTrue((ROOT/'assets'/f"{z['icon']}.svg").exists())
   for q in z.get('questions',[]):
    self.assertEqual(len(q['choices']),len(set(q['choices'])))
    self.assertIn(q['answer'],q['choices'])
    self.assertTrue(2<=len(q['choices'])<=4)
    for c in q['choices']: self.assertTrue((ROOT/'assets'/f'{c}.svg').exists(),c)
    self.assertTrue((ROOT/'voice'/f"{q['voice']}.wav").exists())
 def test_voice_is_local_and_nonempty(self):
  for p in (ROOT/'voice').glob('*.wav'):
   with wave.open(str(p)) as w: self.assertGreater(w.getnframes(),1000)
  self.assertGreaterEqual(len(list((ROOT/'voice').glob('*.wav'))),20)

class AssetTest(unittest.TestCase):
 def test_svgs_are_valid_xml(self):
  import xml.etree.ElementTree as ET
  for p in (ROOT/'assets').glob('*.svg'):
   root=ET.parse(p).getroot(); self.assertEqual(root.attrib['viewBox'],'0 0 256 256')
 def test_embedded_data_matches_json(self):
  gd=(ROOT/'game_data.gd').read_text().split('const ZONES = ',1)[1]
  self.assertEqual(json.loads(gd),json.loads((ROOT/'game.json').read_text())['zones'])
 def test_static_resources_exist(self):
  import re
  s=(ROOT/'main.gd').read_text()
  for n in re.findall(r'\btex\("([a-z0-9_]+)"\)',s): self.assertTrue((ROOT/'assets'/f'{n}.svg').exists(),n)
  for n in re.findall(r'\bsay\("([a-z0-9_]+)"\)',s): self.assertTrue((ROOT/'voice'/f'{n}.wav').exists(),n)

class V2AssetsTest(unittest.TestCase):
 def test_new_voice_and_sound_resources(self):
  self.assertGreaterEqual(len(list((ROOT/'voice').glob('*.wav'))),43)
  self.assertEqual(len(list((ROOT/'sfx').glob('*.wav'))),10)
  for p in (ROOT/'sfx').glob('*.wav'):
   with wave.open(str(p)) as w: self.assertGreater(w.getnframes(),1000)
 def test_activity_targets(self):
  for n in ['basket','sink','lamp','hay','hand','tree','slot_circle','slot_square','slot_triangle']:
   self.assertTrue((ROOT/'assets'/f'{n}.svg').exists(),n)
  for zone in ['home','farm','shapes','garden','pet']:
   for i in range(3): self.assertTrue((ROOT/'voice'/f'act_{zone}{i}.wav').exists())

if __name__=='__main__': unittest.main()
