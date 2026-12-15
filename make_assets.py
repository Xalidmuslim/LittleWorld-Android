import json, subprocess, pathlib
P=pathlib.Path(__file__).parent
A=P/'assets'; V=P/'voice'
A.mkdir(exist_ok=True); V.mkdir(exist_ok=True)
def ell(x,y,rx,ry,c): return f'<ellipse cx="{x}" cy="{y}" rx="{rx}" ry="{ry}" fill="{c}"/>'
def rect(x,y,w,h,r,c): return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" fill="{c}"/>'
def path(d,c): return f'<path d="{d}" fill="{c}"/>'
def line(x,y,x2,y2,c,w=5): return f'<path d="M{x} {y}L{x2} {y2}" stroke="{c}" stroke-width="{w}" stroke-linecap="round"/>'
def eye(x,y): return ell(x,y,5,7,'#434951')+ell(x-1,y-2,1.8,2,'#fff')
def make(n,s,top='#fff6df',bottom='#d8bb91'):
 (A/f'{n}.svg').write_text(f'<svg xmlns="http://www.w3.org/2000/svg" width="256" height="256" viewBox="0 0 256 256"><defs><linearGradient id="g" x1="0" y1="0" x2="0.75" y2="1"><stop offset="0" stop-color="{top}"/><stop offset="1" stop-color="{bottom}"/></linearGradient></defs>{ell(128,221,81,12,"#d9d3c7")}{s}</svg>')
def face(c,ears,extra=''):
 return ears+ell(128,145,78,66,c)+eye(101,138)+eye(155,138)+ell(128,156,9,6,'#ac777a')+path('M115 169 Q128 181 141 169 Q128 191 115 169','#876166')+ell(83,156,12,7,'#efb1a9')+ell(173,156,12,7,'#efb1a9')+extra
make('rabbit',face('url(#g)',ell(94,71,22,57,'#f9eee2')+ell(162,71,22,57,'#f9eee2')+ell(94,65,11,38,'#eeb6c4')+ell(162,65,11,38,'#eeb6c4')),'#fffdf7','#ead9ca')
make('cat',face('url(#g)',path('M54 115 L61 39 Q66 27 77 41 L112 94 Z M144 94 L179 41 Q190 27 195 39 L202 115 Z','#e3a16f')+path('M66 91 L70 54 L96 92 Z M160 92 L186 54 L190 91 Z','#f2b4ac')),'#ffdea8','#e6a16c')
make('dog',face('url(#g)',ell(66,128,29,60,'#a67b60')+ell(190,128,29,60,'#a67b60')),'#fff0cc','#d0a580')
make('cow',face('url(#g)',ell(63,103,30,17,'#a9a2a3')+ell(193,103,30,17,'#a9a2a3')+path('M83 100 L86 51 Q103 59 109 96 M147 96 Q153 59 170 51 L173 100','#d0af8b'),ell(128,177,39,22,'#edc3c0')+ell(113,175,4,5,'#9b7377')+ell(143,175,4,5,'#9b7377')),'#fffdf4','#d8cfc4')
make('apple',ell(99,145,58,65,'url(#g)')+ell(155,145,58,65,'url(#g)')+path('M128 89 Q125 51 142 44 L148 48 Q134 66 137 90','#836048')+path('M138 72 Q177 23 200 55 Q176 85 138 72','#7da973')+ell(84,118,12,24,'#fcb1a1'),'#fa8d80','#cb554f')
make('pear',path('M122 66 Q154 49 164 103 Q170 120 193 151 Q216 207 153 220 Q91 233 57 193 Q35 151 82 114 Q104 95 108 78 Z','url(#g)')+line(128,68,139,42,'#81634d',9)+path('M139 57 Q174 26 192 51 Q172 70 139 57','#78a36f'),'#e5e9a1','#9cb55e')
make('orange',ell(128,145,72,72,'url(#g)')+path('M127 77 Q152 31 189 54 Q170 85 127 77','#78a66a')+ell(92,112,13,22,'#ffdc9b'),'#ffcd79','#e99743')
make('carrot',path('M68 87 Q132 64 192 100 Q172 164 128 224 Q113 239 106 212 Z','url(#g)')+path('M116 88 Q64 23 93 29 Q122 40 127 81 Q123 9 151 25 Q169 36 141 85 Q189 36 200 59 Q207 80 153 93','#80aa72')+line(84,116,111,125,'#de944d')+line(152,143,171,149,'#de944d'),'#ffcc7b','#e39043')
make('house',rect(53,99,150,119,15,'url(#g)')+path('M32 111 L119 31 Q128 23 137 31 L224 111 Z','#c98e85')+rect(105,149,47,69,14,'#9e7b6d')+rect(65,122,31,34,7,'#b2d8de')+rect(160,122,31,34,7,'#b2d8de')+ell(140,184,3,3,'#f6d48f'),'#fff0ce','#e6be91')
make('farm',rect(52,106,152,112,13,'#c98e85')+path('M30 111 L65 56 L190 56 L226 111 Z','#a77765')+rect(92,145,72,73,9,'#f7d8b7')+line(94,149,162,211,'#bd8e79',7)+line(162,149,94,211,'#bd8e79',7)+rect(115,79,26,23,4,'#e6c19a'))
make('bed',rect(36,133,185,69,16,'#a5816c')+rect(42,103,63,67,13,'#c3a68c')+rect(42,144,177,48,13,'#f1dfca')+rect(102,143,117,49,12,'url(#g)')+rect(40,187,13,33,5,'#a5816c')+rect(205,187,13,33,5,'#a5816c'),'#c7c1eb','#a3a2d5')
make('cup',path('M64 82 L176 82 L165 193 Q163 213 122 213 Q81 213 77 193 Z','url(#g)')+f'<path d="M174 108 Q231 91 218 151 Q211 171 170 169" fill="none" stroke="#78aeb0" stroke-width="13"/>'+ell(120,83,56,13,'#a4ced0'),'#d5ebe8','#78aeb0')
make('toy',rect(61,74,134,144,23,'url(#g)')+rect(96,44,64,39,10,'#c8a47f')+ell(103,126,17,17,'#fff6dc')+ell(153,126,17,17,'#fff6dc')+rect(96,167,64,13,5,'#ba8268'),'#f6d29a','#d5a77d')
make('soap',rect(51,105,154,100,35,'url(#g)')+ell(94,130,21,9,'#f8e6ee')+ell(186,79,18,18,'#cce8ea')+ell(160,50,12,12,'#d7eff0')+ell(213,45,9,9,'#e4f1ef'),'#f6d6df','#dca4b9')
make('water',path('M128 35 Q117 61 80 112 Q36 176 77 207 Q128 247 179 207 Q220 176 176 112 Z','url(#g)')+ell(100,148,12,24,'#d3f0f3'),'#bce3ee','#6ba9ce')
make('red_circle',ell(128,132,81,81,'url(#g)'),'#fca7a0','#d96a67')
make('blue_square',rect(48,52,160,160,24,'url(#g)'),'#b7dceb','#75a9ce')
make('green_triangle',path('M114 49 Q128 26 142 49 L219 188 Q229 210 203 210 L53 210 Q27 210 37 188 Z','url(#g)'),'#d3e6ab','#8eb56e')
make('yellow_star',path('M128 36 L156 94 L221 103 L174 149 L185 215 L128 184 L71 215 L82 149 L35 103 L100 94 Z','url(#g)'),'#ffe9a3','#e5b453')
make('shapes',ell(76,88,49,49,'#e4a29b')+rect(122,99,89,89,16,'#8eb9d1')+path('M75 132 L132 218 L19 218 Z','#a7c58c'))
make('puzzle',path('M51 53 H110 Q103 75 128 75 Q153 75 146 53 H205 V111 Q228 105 228 130 Q228 155 205 149 V205 H145 Q153 181 128 181 Q103 181 111 205 H51 V148 Q73 155 73 130 Q73 105 51 112 Z','url(#g)'),'#c4d6eb','#9caacb')
make('paint',ell(119,134,88,72,'url(#g)')+ell(173,159,23,18,'#fff7e6')+ell(64,131,13,13,'#da9296')+ell(88,93,13,13,'#e3bd70')+ell(132,84,13,13,'#90b88c')+ell(168,105,13,13,'#8bb6ce')+path('M152 185 L205 45 L215 48 L177 195 Z','#9c7965')+path('M152 185 Q128 211 148 225 Q169 222 177 195 Z','#ca8995'),'#f8e9c9','#dbbb92')
make('cards',rect(39,70,111,143,15,'#a1c6c7')+rect(108,43,111,143,15,'url(#g)')+path('M163 143 Q118 112 140 92 Q151 82 163 97 Q175 82 187 92 Q209 112 163 143','#e9a0a9'),'#f9f0e2','#e1cdb7')
for n in range(1,4):
 s=''
 for i in range(n):
  x=128+(i-(n-1)/2)*70; s+=ell(x-10,140,27,34,'#e58c79')+ell(x+10,140,27,34,'#e58c79')+line(x,110,x+4,94,'#87694f',5)+ell(x+13,101,12,5,'#94b477')
 make(f'count{n}',s)
voices={'welcome':'Выбери, куда хочешь пойти.','good':'Молодец! У тебя получилось.','retry':'Попробуй ещё раз.','memory':'Открой две одинаковые картинки.','puzzle':'Выбери кусочек, потом его место на картинке.','paint':'Выбери цвет и рисуй пальчиком.','done':'Ты справилась!','limit':'Пора немного отдохнуть.'}
zones=[]
def zone(id,title,icon,color,qs=None):
 z=dict(id=id,title=title,icon=icon,color=color)
 if qs:
  z['questions']=[]
  for i,(prompt,choices,answer) in enumerate(qs):
   key=f'{id}{i}'; voices[key]=prompt; z['questions'].append(dict(prompt=prompt,choices=choices,answer=answer,voice=key))
 zones.append(z)
zone('home','Мой дом','house','#f6dfc9', [('На чём мы спим?',['bed','cup','toy'],'bed'),('Из чего мы пьём?',['cup','bed','soap'],'cup'),('Чем мы моем руки?',['soap','toy','cup'],'soap')])
zone('farm','Весёлая ферма','farm','#e2ebcc',[('Найди корову.',['cow','cat','dog'],'cow'),('Кто говорит мяу?',['rabbit','cat','cow'],'cat'),('Кто говорит гав-гав?',['cat','dog','rabbit'],'dog')])
zone('shapes','Цвета и фигуры','shapes','#dfebf1',[('Найди красный круг.',['red_circle','blue_square','green_triangle'],'red_circle'),('Где синий квадрат?',['yellow_star','blue_square','red_circle'],'blue_square'),('Покажи зелёный треугольник.',['green_triangle','yellow_star','blue_square'],'green_triangle'),('Найди жёлтую звёздочку.',['red_circle','yellow_star','green_triangle'],'yellow_star')])
zone('garden','Фруктовый сад','apple','#f6e5bb',[('Найди яблоко.',['apple','pear','orange'],'apple'),('Где груша?',['orange','apple','pear'],'pear'),('Где два яблока?',['count1','count2','count3'],'count2'),('Где три яблока?',['count3','count1','count2'],'count3')])
zone('puzzle','Пазлы','puzzle','#e3dff1')
zone('paint','Рисование','paint','#f3dfe7')
zone('memory','Найди пару','cards','#dceee6')
zone('pet','Мой питомец','rabbit','#f2e3d3',[('Зайка проголодался. Чем его угостим?',['soap','carrot','toy'],'carrot'),('Зайка хочет пить. Дадим ему воду.',['water','bed','toy'],'water'),('Зайке пора спать. Где его кроватка?',['cup','bed','carrot'],'bed')])
(P/'game.json').write_text(json.dumps({'zones':zones},ensure_ascii=False,indent=2))
for key,value in voices.items():
 subprocess.run(['espeak','-v','ru','-s','135','-p','57','-a','65','-w',str(V/f'{key}.wav'),value],check=True)
