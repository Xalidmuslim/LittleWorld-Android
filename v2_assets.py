import math, random, wave, struct
from pathlib import Path
import subprocess
P=Path(__file__).parent
A=P/'assets'; V=P/'voice'
# The existing generator supplies ell/rect/path/line/make and voice dictionary.
def add_v2(make,ell,rect,path,line,voices):
    make('basket',path('M42 108 L214 108 L186 211 Q128 229 70 211 Z','#bf946d')+path('M44 108 Q128 5 212 108 L196 111 Q128 30 60 111 Z','#987652')+rect(38,99,180,22,10,'#edc9a0'))
    make('sink',rect(35,119,186,98,22,'#95c0c5')+ell(128,123,88,31,'#def0ed')+ell(128,123,68,21,'#8eafb0')+path('M118 117 L118 61 Q118 38 150 38 L176 38 L176 62 L151 62 Q140 62 140 74 L140 117 Z','#adb9b8'))
    make('lamp',rect(119,100,18,112,8,'#9b795a')+ell(128,211,52,10,'#ba9270')+path('M79 45 L177 45 L203 124 L53 124 Z','url(#g)')+ell(128,124,75,8,'#e1b661'),'#fff1bc','#edc46f')
    make('hay',rect(50,87,156,111,25,'url(#g)')+line(91,90,91,195,'#a18c53',8)+line(165,90,165,195,'#a18c53',8)+line(59,130,196,130,'#e9c87a',6),'#eddb95','#d4b366')
    make('hand',path('M87 128 L77 96 Q73 83 84 78 Q98 74 105 93 L111 115 L111 56 Q112 40 127 43 Q139 46 139 62 L139 103 L149 53 Q152 38 165 42 Q177 46 174 61 L167 112 L179 77 Q185 64 198 71 Q210 79 205 92 L188 155 Q177 211 137 217 Q99 214 85 176 L62 145 Q53 132 64 125 Q75 117 87 128 Z','url(#g)'),'#f7d8b8','#d7a47e')
    make('tree',rect(115,130,26,84,9,'#a28060')+ell(128,107,75,75,'url(#g)')+ell(87,99,38,46,'#b7d19b')+ell(167,117,43,48,'#88af79'),'#b6d59c','#7da96c')
    make('slot_circle',rect(29,29,198,198,22,'#ddc6a9')+ell(128,128,76,76,'#987c65')+ell(128,128,68,68,'#f5e7d0'))
    make('slot_square',rect(29,29,198,198,22,'#ddc6a9')+rect(52,52,152,152,15,'#987c65')+rect(60,60,136,136,13,'#f5e7d0'))
    make('slot_triangle',rect(29,29,198,198,22,'#ddc6a9')+path('M128 44 L216 205 L40 205 Z','#987c65')+path('M128 60 L202 197 L54 197 Z','#f5e7d0'))
    voices.update({
      'act_home0':'Положи игрушки в коробку.','act_home1':'Помой чашку в раковине.','act_home2':'Включи лампу.',
      'act_farm0':'Угости корову сеном.','act_farm1':'Дай собачке воды.','act_farm2':'Погладь котика.',
      'act_shapes0':'Положи круг в круглое окошко.','act_shapes1':'Положи квадрат в квадратное окошко.','act_shapes2':'Положи треугольник в треугольное окошко.',
      'act_garden0':'Собери два яблока в корзинку.','act_garden1':'Собери три груши.','act_garden2':'Полей дерево водичкой.',
      'act_pet0':'Угости зайку морковкой.','act_pet1':'Вымой зайку мылом.','act_pet2':'Уложи зайку спать.',
      'hint':'Вот этот предмет. Попробуй его.','select':'Выбери предмет и покажи, куда его положить.','map':'Выбери местечко, куда хочешь отправиться.','free_play':'Потрогай предметы. Здесь можно играть как захочешь.','free_sort':'Возьми фигурку пальчиком и перенеси в её окошко. Можно просто нажать.','free_memory':'Открывай карточки и ищи одинаковые картинки.','free_garden':'Нажми на фрукт, и он попадёт в корзинку.','art_saved':'Твой рисунок сохранён!','art_full':'Сначала нарисуй что-нибудь или покажи галерею взрослому.'})
def speak(voices):
    # Build-time local synthesis. No model or network dependency in the APK.
    for key,value in voices.items():
        dest=V/f'{key}.wav'
        proc=subprocess.run(['RHVoice-test','-p','anna','-o',str(dest)],input=value.encode('utf-8'),capture_output=True,check=True)
        with wave.open(str(dest),'rb') as w:
            if w.getnframes()<1000: raise RuntimeError(f'Empty voice: {key}')
def sounds():
    target=P/'sfx';target.mkdir(exist_ok=True)
    sr=22050
    for name,dur in {'wood':.19,'click':.12,'water':.55,'fruit':.22,'cow':.65,'dog':.35,'cat':.45,'sleep':.6,'card':.19,'success':.28}.items():
        rng=random.Random(name)
        samples=[]
        lp=0
        for i in range(int(sr*dur)):
            t=i/sr
            envelope=min(1,t/.025)*max(0,1-t/dur)**1.5
            noise=rng.uniform(-1,1);lp=.9*lp+.1*noise
            if name=='water': value=.35*lp+.12*math.sin(2*math.pi*(200+180*t)*t)
            elif name=='cow': value=.55*math.sin(2*math.pi*(100-24*t)*t)+.15*math.sin(2*math.pi*208*t)
            elif name=='dog': value=.5*math.sin(2*math.pi*(170+65*t)*t)*(.6+.4*math.sin(2*math.pi*12*t))+.3*lp
            elif name=='cat': value=.48*math.sin(2*math.pi*(490-130*t)*t)+.1*math.sin(2*math.pi*930*t)
            elif name=='sleep': value=.24*lp+.14*math.sin(2*math.pi*95*t)
            elif name in ['wood','card','click']: value=.5*math.sin(2*math.pi*(210 if name=='wood' else 340)*t)*math.exp(-20*t)+.18*lp
            else: value=.5*math.sin(2*math.pi*(410-180*t)*t)
            samples.append(int(32767*.36*envelope*max(-1,min(1,value))))
        with wave.open(str(target/f'{name}.wav'),'wb') as w:
            w.setnchannels(1);w.setsampwidth(2);w.setframerate(sr);w.writeframes(struct.pack('<'+'h'*len(samples),*samples))
