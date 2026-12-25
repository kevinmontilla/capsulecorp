# -*- coding: utf-8 -*-
"""Genera assets/data/names_es.json: nombres de ejercicios en español.

Traduce por piezas (movimiento, variantes, material). Si alguna palabra no está
en el diccionario ni el nombre en tool/names_manual.txt, el ejercicio se queda sin traducir y la app muestra el inglés.
Uso: python tool/translate_names.py [--pendientes]
"""
import json, re, sys, collections
# Movimientos: (español, género)
H = {
 'bench press':('press de banca','m'),'chest press':('press de pecho','m'),'shoulder press':('press de hombros','m'),
 'military press':('press militar','m'),'overhead press':('press por encima de la cabeza','m'),'floor press':('press en el suelo','m'),'leg press':('prensa de piernas','f'),
 'arnold press':('press Arnold','m'),'push press':('push press','m'),'pallof press':('press Pallof','m'),'french press':('press francés','m'),'calf press':('press de gemelos','m'),
 'bench dip':('fondo en banco','m'),'triceps dip':('fondo de tríceps','m'),'chest dip':('fondo de pecho','m'),'triceps press':('press de tríceps','m'),'press':('press','m'),'presses':('press','m'),
 'pull up':('dominada','f'),'pull ups':('dominadas','f'),'pull-up':('dominada','f'),'chin up':('dominada supina','f'),'chin-up':('dominada supina','f'),'chin ups':('dominadas supinas','f'),'muscle up':('muscle-up','m'),'muscle-up':('muscle-up','m'),
 'push up':('flexión','f'),'push-up':('flexión','f'),'pushup':('flexión','f'),'push ups':('flexiones','f'),'push-ups':('flexiones','f'),'handstand push up':('flexión haciendo el pino','f'),'handstand push-up':('flexión haciendo el pino','f'),
 'sit up':('abdominal completo','m'),'sit-up':('abdominal completo','m'),'sit-ups':('abdominales completos','m'),'crunch':('encogimiento abdominal','m'),'crunches':('encogimientos abdominales','m'),'reverse crunch':('encogimiento inverso','m'),'bicycle crunch':('encogimiento de bicicleta','m'),
 'v-up':('abdominal en V','m'),'v up':('abdominal en V','m'),'toe touch':('toque de puntas','m'),'leg raise':('elevación de piernas','f'),'leg-raise':('elevación de piernas','f'),'knee raise':('elevación de rodillas','f'),'calf raise':('elevación de gemelos','f'),'calf raises':('elevaciones de gemelos','f'),'hip raise':('elevación de cadera','f'),'leg-hip raise':('elevación de piernas y cadera','f'),'leg hip raise':('elevación de piernas y cadera','f'),
 'lateral raise':('elevación lateral','f'),'side raise':('elevación lateral','f'),'front raise':('elevación frontal','f'),'rear delt raise':('elevación para deltoides posterior','f'),'rear lateral raise':('elevación lateral posterior','f'),'delt raise':('elevación de deltoides','f'),'y-raise':('elevación en Y','f'),'t-raise':('elevación en T','f'),'raise':('elevación','f'),'raises':('elevaciones','f'),'glute-ham raise':('elevación de glúteo e isquios','f'),'glute ham raise':('elevación de glúteo e isquios','f'),
 'deadlift':('peso muerto','m'),'good morning':('buenos días','m'),'squat':('sentadilla','f'),'squats':('sentadillas','f'),'hack squat':('sentadilla hack','f'),'front squat':('sentadilla frontal','f'),'split squat':('sentadilla dividida','f'),'split squats':('sentadillas divididas','f'),'jump squat':('sentadilla con salto','f'),'squat jump':('sentadilla con salto','f'),'pistol squat':('sentadilla a una pierna','f'),'pistol squats':('sentadillas a una pierna','f'),'goblet squat':('sentadilla goblet','f'),'zercher squat':('sentadilla Zercher','f'),'overhead squat':('sentadilla con peso sobre la cabeza','f'),'sissy squat':('sentadilla sissy','f'),
 'lunge':('zancada','f'),'lunges':('zancadas','f'),'step up':('subida al cajón','f'),'step-up':('subida al cajón','f'),'step ups':('subidas al cajón','f'),
 'hammer curl':('curl martillo','m'),'biceps curl':('curl de bíceps','m'),'bicep curl':('curl de bíceps','m'),'biceps curls':('curl de bíceps','m'),'concentration curl':('curl concentrado','m'),'preacher curl':('curl predicador','m'),'spider curl':('curl araña','m'),'zottman curl':('curl Zottman','m'),'drag curl':('curl drag','m'),'prone curl':('curl boca abajo','m'),'leg curl':('curl femoral','m'),'hamstring curl':('curl femoral','m'),'wrist curl':('curl de muñeca','m'),'finger curls':('curl de dedos','m'),'curl':('curl','m'),'curls':('curl','m'),
 'leg extension':('extensión de piernas','f'),'triceps extension':('extensión de tríceps','f'),'tricep extension':('extensión de tríceps','f'),'back extension':('extensión lumbar','f'),'hip extension':('extensión de cadera','f'),'extension':('extensión','f'),'hyperextension':('hiperextensión','f'),'hyper extension':('hiperextensión','f'),
 'pushdown':('extensión de tríceps en polea','f'),'pulldown':('jalón','m'),'pull down':('jalón','m'),'pull-down':('jalón','m'),'lat pulldown':('jalón al pecho','m'),'pullover':('pullover','m'),'pull over':('pullover','m'),'pull through':('tirón entre las piernas','m'),
 'rear delt fly':('apertura para deltoides posterior','f'),'rear fly':('apertura posterior','f'),'reverse fly':('apertura inversa','f'),'fly':('apertura','f'),'flyes':('aperturas','f'),'crossover':('cruce de poleas','m'),'cross-over':('cruce de poleas','m'),'crossovers':('cruce de poleas','m'),
 'upright row':('remo al mentón','m'),'t-bar row':('remo en barra T','m'),'t bar row':('remo en barra T','m'),'row':('remo','m'),'face pull':('tirón a la cara','m'),'shrug':('encogimiento de hombros','m'),
 'kickback':('patada trasera','f'),'kickbacks':('patadas traseras','f'),'donkey kick':('patada de burro','f'),'kick':('patada','f'),'kicks':('patadas','f'),'dip':('fondo','m'),'dips':('fondos','m'),
 'plank':('plancha','f'),'side plank':('plancha lateral','f'),'front plank':('plancha frontal','f'),'side bridge':('puente lateral','m'),'glute bridge':('puente de glúteos','m'),'bridge':('puente','m'),'hip thrust':('empuje de cadera','m'),'hip thrusts':('empujes de cadera','m'),
 'russian twist':('giro ruso','m'),'twist':('giro','m'),'twists':('giros','m'),'side bend':('inclinación lateral','f'),'side bends':('inclinaciones laterales','f'),'rollout':('rodada abdominal','f'),'rollerout':('rodada abdominal','f'),
 'clean and jerk':('dos tiempos','m'),'clean and press':('cargada y press','f'),'power clean':('cargada de potencia','f'),'hang clean':('cargada colgante','f'),'clean':('cargada','f'),'jerk':('envión','m'),'snatch':('arrancada','f'),'swing':('balanceo','m'),'thruster':('thruster','m'),'windmill':('molino','m'),'turkish get up':('levantamiento turco','m'),
 'burpee':('burpee','m'),'mountain climber':('escalador','m'),'jump rope':('salto a la comba','m'),'box jump':('salto al cajón','m'),'jump':('salto','m'),'jumps':('saltos','m'),'run':('carrera','f'),'walking':('caminata','f'),'walk':('paso','m'),'farmers walk':('paseo del granjero','m'),
 'hip adduction':('aducción de cadera','f'),'hip abduction':('abducción de cadera','f'),'adduction':('aducción','f'),'abduction':('abducción','f'),'internal rotation':('rotación interna','f'),'external rotation':('rotación externa','f'),'rotation':('rotación','f'),'pronation':('pronación','f'),'supination':('supinación','f'),
 'calf stretch':('estiramiento de gemelos','m'),'hamstring stretch':('estiramiento de isquios','m'),'chest stretch':('estiramiento de pecho','m'),'back stretch':('estiramiento de espalda','m'),'triceps stretch':('estiramiento de tríceps','m'),'piriformis stretch':('estiramiento del piramidal','m'),'quads stretch':('estiramiento de cuádriceps','m'),'spine stretch':('estiramiento de columna','m'),'stretch':('estiramiento','m'),
 'throw':('lanzamiento','m'),'slam':('lanzamiento al suelo','m'),'planche':('plancha de calistenia','f'),'scapula push up':('flexión escapular','f'),'scapula push-up':('flexión escapular','f'),'skull crusher':('rompecráneos','m'),'skullcrusher':('rompecráneos','m'),'inchworm':('oruga','f'),'bear crawl':('paso del oso','m'),'jack knife':('navaja','f'),'jackknife':('navaja','f'),'flutter kicks':('patadas de aleteo','f'),'jumping jack':('jumping jack','m'),'ankle circles':('círculos de tobillo','m'),'wrist circles':('círculos de muñeca','m'),'dead bug':('bicho muerto','m'),'superman push-up':('flexión Superman','f'),'lying lifting':('elevación tumbada','f'),
 'leg pull in':('recogida de piernas','f'),'hip lift':('elevación de cadera','f'),
}
# Adjetivos: (masculino, femenino)
A = {
 'incline':('inclinado','inclinada'),'decline':('declinado','declinada'),'seated':('sentado',)*2,'sitted':('sentado',)*2,'standing':('de pie',)*2,'lying':('tumbado',)*2,
 'kneeling':('de rodillas',)*2,'half kneeling':('con una rodilla en el suelo',)*2,'prone':('boca abajo',)*2,'supine':('boca arriba',)*2,'hanging':('colgado',)*2,'hang':('colgante',)*2,'suspended':('en suspensión',)*2,
 'alternate':('alterno','alterna'),'alternating':('alterno','alterna'),'reverse':('inverso','inversa'),'revers':('inverso','inversa'),'inverse':('inverso','inversa'),'inverted':('invertido','invertida'),
 'lateral':('lateral',)*2,'side':('lateral',)*2,'front':('frontal',)*2,'rear':('posterior',)*2,'forward':('hacia delante',)*2,'backward':('hacia atrás',)*2,'back':('de espalda',)*2,'behind back':('por detrás de la espalda',)*2,'behind the back':('por detrás de la espalda',)*2,'behind neck':('tras nuca',)*2,'behind the neck':('tras nuca',)*2,'behind head':('tras la cabeza',)*2,'overhead':('sobre la cabeza',)*2,
 'close grip':('con agarre cerrado',)*2,'close-grip':('con agarre cerrado',)*2,'narrow grip':('con agarre cerrado',)*2,'wide grip':('con agarre ancho',)*2,'wide-grip':('con agarre ancho',)*2,'reverse grip':('con agarre supino',)*2,'reverse-grip':('con agarre supino',)*2,'underhand grip':('con agarre supino',)*2,'underhand':('con agarre supino',)*2,'overhand grip':('con agarre prono',)*2,'overhand':('con agarre prono',)*2,'neutral grip':('con agarre neutro',)*2,'hammer grip':('con agarre neutro',)*2,'parallel grip':('con agarre paralelo',)*2,'mixed grip':('con agarre mixto',)*2,'v-grip':('con agarre en V',)*2,'hammer':('con agarre neutro',)*2,'rotational':('con giro',)*2,'rotating':('con giro',)*2,
 'one arm':('a un brazo',)*2,'one-arm':('a un brazo',)*2,'single arm':('a un brazo',)*2,'one hand':('a una mano',)*2,'one arms':('a un brazo',)*2,'two arm':('a dos brazos',)*2,'two hand':('a dos manos',)*2,'one leg':('a una pierna',)*2,'one-leg':('a una pierna',)*2,'one legged':('a una pierna',)*2,'single leg':('a una pierna',)*2,'single-leg':('a una pierna',)*2,'single legged':('a una pierna',)*2,'two legs':('a dos piernas',)*2,'double leg':('a dos piernas',)*2,'double':('doble',)*2,'unilateral':('unilateral',)*2,'alternate leg':('alternando piernas',)*2,'alternate arm':('alternando brazos',)*2,
 'bent over':('con el torso inclinado',)*2,'bent-over':('con el torso inclinado',)*2,'bent knee':('con rodillas flexionadas',)*2,'bent leg':('con piernas flexionadas',)*2,'bent arm':('con brazos flexionados',)*2,'straight arm':('con brazos rectos',)*2,'straight leg':('con piernas rectas',)*2,'straight-leg':('con piernas rectas',)*2,'stiff leg':('con piernas rígidas',)*2,'stiff legged':('con piernas rígidas',)*2,'straight back':('con espalda recta',)*2,'straight':('recto','recta'),
 'high':('alto','alta'),'low':('bajo','baja'),'full':('completo','completa'),'deep':('profundo','profunda'),'wide':('ancho','ancha'),'narrow':('estrecho','estrecha'),'close':('cerrado','cerrada'),'wide stance':('con pies separados',)*2,'narrow stance':('con pies juntos',)*2,
 'romanian':('rumano','rumana'),'bulgarian':('búlgaro','búlgara'),'sumo':('sumo',)*2,'pendlay':('Pendlay',)*2,'jefferson':('Jefferson',)*2,'zercher':('Zercher',)*2,'cuban':('cubano','cubana'),'archer':('arquero','arquera'),'diamond':('diamante',)*2,'hindu':('hindú',)*2,'spider':('araña',)*2,'russian':('ruso','rusa'),'svend':('Svend',)*2,'jm':('JM',)*2,'tate':('Tate',)*2,'scott':('Scott',)*2,'cossack':('cosaco','cosaca'),'korean':('coreano','coreana'),'guillotine':('guillotina',)*2,'gironda':('Gironda',)*2,'sternum':('al esternón',)*2,'curtsey':('en reverencia',)*2,'renegade':('renegado','renegada'),'skater':('patinador','patinadora'),'pike':('en pica',)*2,'frog':('de rana',)*2,'butterfly':('mariposa',)*2,'power':('de potencia',)*2,'hack':('hack',)*2,'goblet':('goblet',)*2,'plyo':('pliométrico','pliométrica'),'clap':('con palmada',)*2,'isometric':('isométrico','isométrica'),'dynamic':('dinámico','dinámica'),'negative':('en negativo',)*2,'modified':('adaptado','adaptada'),'weighted':('con lastre',)*2,'assisted':('asistido','asistida'),'self assisted':('autoasistido','autoasistida'),'bodyweight':('con peso corporal',)*2,'body weight':('con peso corporal',)*2,'cross body':('cruzado','cruzada'),'twisting':('con giro',)*2,'twisted':('con giro',)*2,'jumping':('con salto',)*2,'walking':('caminando',)*2,'circular':('circular',)*2,'vertical':('vertical',)*2,'horizontal':('horizontal',)*2,'flat':('plano','plana'),'oblique':('para oblicuos',)*2,'biceps':('de bíceps',)*2,'bicep':('de bíceps',)*2,'triceps':('de tríceps',)*2,'tricep':('de tríceps',)*2,'chest':('de pecho',)*2,'shoulder':('de hombros',)*2,'calf':('de gemelos',)*2,'hip':('de cadera',)*2,'leg':('de piernas',)*2,'legs':('de piernas',)*2,'knee':('de rodillas',)*2,'arm':('de brazos',)*2,'wrist':('de muñeca',)*2,'neck':('de cuello',)*2,'glute':('de glúteos',)*2,'lat':('de dorsales',)*2,'rear delt':('para deltoides posterior',)*2,'inner thigh':('de aductores',)*2,'preacher':('en banco Scott',)*2,'concentration':('concentrado','concentrada'),'split':('dividido','dividida'),'static':('estático','estática'),'arms':('de brazos',)*2,'elbow':('de codo',)*2,'upper':('superior',)*2,'lower':('inferior',)*2,'middle':('medio','media'),'inner':('interno','interna'),'cross':('cruzado','cruzada'),'arnold':('Arnold',)*2,'kipping':('con balanceo',)*2,'prisoner':('con manos en la nuca',)*2,'sideways':('de lado',)*2,'left':('izquierdo','izquierda'),'elevated':('elevado','elevada'),'quick feet':('con pies rápidos',)*2,'military':('militar',)*2,'landmine':('landmine',)*2,'drop':('con caída',)*2,'pulse':('con rebote',)*2,'single':('individual',)*2,
}
# Material y complementos: van al final
E = {
 'dumbbell':'con mancuerna','dumbbells':'con mancuernas','barbell':'con barra','olympic barbell':'con barra olímpica','ez barbell':'con barra Z','ez-barbell':'con barra Z','ez bar':'con barra Z','ez-bar':'con barra Z','sz-bar':'con barra Z','trap bar':'con barra hexagonal','cable':'en polea','cable rope':'en polea con cuerda','smith':'en máquina Smith','smith machine':'en máquina Smith','lever':'en máquina','machine':'en máquina','sled':'en prensa','kettlebell':'con pesa rusa','band':'con banda','resistance band':'con banda elástica','rope':'con cuerda','medicine ball':'con balón medicinal','stability ball':'en pelota','exercise ball':'en pelota','on exercise ball':'en pelota','on stability ball':'en pelota','on a stability ball':'en pelota','bosu ball':'en bosu','on bosu ball':'en bosu','roller':'con rodillo','on bench':'en banco','on a bench':'en banco','bench':'en banco','on floor':'en el suelo','on the floor':'en el suelo','floor':'en el suelo','against wall':'contra la pared','against a wall':'contra la pared','wall':'en la pared','wheel':'con rueda','with rope':'con cuerda','with bar':'con barra','with v-bar':'con barra en V','v-bar':'con barra en V','v bar':'con barra en V','v-bar attachment':'con barra en V','straight bar':'con barra recta','bar':'con barra','on parallel bars':'en paralelas','parallel bars':'en paralelas','with towel':'con toalla','towel':'con toalla','with chair':'con silla','chair':'en silla','with support':'con apoyo','support':'con apoyo','with stability ball':'con pelota','with arm blaster':'con arm blaster','arm blaster':'con arm blaster','high pulley':'en polea alta','low pulley':'en polea baja','with straight bar':'con barra recta','with back support':'con apoyo de espalda','back pov':'(vista trasera)','side pov':'(vista lateral)','male':'','female':'','with rope attachment':'con cuerda','rope attachment':'con cuerda','with bent knees':'con rodillas flexionadas','with straight legs':'con piernas rectas','on knees':'de rodillas','palms in':'con palmas enfrentadas','palms down':'con palmas hacia abajo','palms up':'con palmas hacia arriba','palm in':'con palma hacia dentro','with twist':'con giro','and twist':'con giro','to chest':'al pecho','to waist':'a la cintura','with throw down':'con empujón hacia abajo','feet on ball':'con los pies en la pelota','on treadmill':'en cinta','treadmill':'en cinta','equipment':'con aparato','stationary bike':'en bicicleta estática','elliptical machine':'en elíptica','full range of motion':'con recorrido completo','over bench':'sobre banco','over a bench':'sobre banco','over exercise ball':'sobre pelota','bosu':'en bosu','on box':'en cajón','box':'en cajón','from deficit':'en déficit','with leg raise':'con elevación de piernas','leg raised':'con pierna elevada','2 sec hold':'','to knees':'a las rodillas','bench support':'con apoyo en banco','hands clasped':'con manos juntas','incline bench':'en banco inclinado','decline bench':'en banco declinado','gripless':'sin agarre','with feet on wall':'con los pies en la pared','plate loaded':'con discos','(plate loaded)':'con discos','plate':'con disco','ez bar attachment':'con barra Z','suspender':'en suspensión','captains chair':'en silla romana','roman chair':'en silla romana','gymnastic rings':'en anillas','ring':'en anillas','on rings':'en anillas',
}
SKIP={'the','a','of','and','with','on','in','exercise','version'}
ALL={}
for k in H: ALL[k]='H'
for k in A: ALL.setdefault(k,'A')
for k in E: ALL.setdefault(k,'E')
MAXN=max(len(k.split()) for k in ALL)
def one(name):
    s=name.lower().replace('в','v').replace('–','-').replace(',',' ')
    ver=re.search(r'v\.? ?(\d)',s); s=re.sub(r'\(?\bv\.? ?\d\)?','',s) if ver else s
    s=re.sub(r'[()]',' ',s).replace('°',' ')
    w=s.split(); i=0; heads=[];adj=[];eq=[];bad=[]
    # el movimiento es la última pieza H más larga
    seq=[]
    while i<len(w):
        for n in range(min(MAXN,len(w)-i),0,-1):
            p=' '.join(w[i:i+n])
            if p in ALL: seq.append((ALL[p],p)); i+=n; break
        else:
            if w[i] in SKIP or w[i]=='-': pass
            else: bad.append(w[i])
            i+=1
    for t,p in seq: (heads if t=='H' else adj if t=='A' else eq).append(p)
    if bad or len(heads)!=1: return None,(bad or ['<%d movimientos>'%len(heads)])
    h,g=H[heads[0]]; out=[h]
    forms=[A[a][0 if g=='m' else 1] for a in adj]
    plural=h.endswith('s') and heads[0].endswith('s') and not heads[0].endswith('press')
    if plural: forms=[f+'s' if ' ' not in f and f[-1] in 'oae' else f for f in forms]
    # primero lo corto (inclinado), después las locuciones (a un brazo)
    forms=sorted(dict.fromkeys(forms),key=lambda f:' ' in f)
    forms=[f for f in forms if f not in h]
    gear=[E[e] for e in dict.fromkeys(eq) if E[e] and E[e] not in h]
    gear=[x for k,x in enumerate(gear) if x not in gear[:k]]
    # «con A con B con C» -> «con A, B y C»
    parts=out+forms+gear
    cons=[x[4:] for x in parts if x.startswith('con ')]
    rest=[x for x in parts if not x.startswith('con ')]
    if cons: rest.append('con '+(', '.join(cons[:-1])+' y ' if len(cons)>1 else '')+cons[-1])
    text=' '.join(rest)
    # si repite preposición con el mismo material genérico
    if 'en polea con cuerda' in text: text=text.replace(' con cuerda','',text.count(' con cuerda')-1)
    text=text[0].upper()+text[1:]
    return text+(f' (versión {ver.group(1)})' if ver else ''),None
if __name__=='__main__':
    sys.stdout.reconfigure(encoding='utf-8')
    d=json.load(open('assets/data/exercises_es.json',encoding='utf8'))
    norm=lambda t:' '.join(t.lower().replace('в','').split())
    manual=dict(tuple(x.strip() for x in l.split(' = ',1)) for l in open('tool/names_manual.txt',encoding='utf8') if ' = ' in l)
    manual={norm(k):v for k,v in manual.items()}
    out={};miss=collections.Counter();left=[]
    for e in d:
        t,b=manual.get(norm(e['name'])),None
        if not t: t,b=one(e['name'])
        if t: out[e['id']]=t
        else: left.append(e['name']); miss.update(b)
    # nombres que coinciden: se numeran
    groups=collections.defaultdict(list)
    for k,v in out.items(): groups[v].append(k)
    dup=0
    for v,ks in groups.items():
        if len(ks)>1:
            for n,k in enumerate(ks[1:],2): out[k]=f'{v} (variante {n})'; dup+=1
    json.dump(out,open('assets/data/names_es.json','w',encoding='utf8'),ensure_ascii=False,indent=0)
    print(len(out),'de',len(d),'traducidos;',dup,'con nombre repetido')
    if '--muestra' in sys.argv:
        import random; random.seed(int(sys.argv[-1]))
        for e in random.sample(d,110): print(e['name'],'=>',out.get(e['id']))
    if '--pendientes' in sys.argv:
        print(miss.most_common(90)); print('\n'.join(n for n in left))
