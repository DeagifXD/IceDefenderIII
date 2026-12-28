"""Original score for Ice Defender III, using only individual CC0 notes and hits
from Sam Gossner & Simon Dalzell's VS Chamber Orchestra Community Edition.
Place the master archive (52ceb8232052f43e60090dbdccc6eff7d0252ac2) in
.tools/vsco.zip. No performances of existing songs or external MIDI are used.
"""
from pathlib import Path
import io, re, sys, zipfile, functools
import numpy as np
import soundfile as sf
from chapters import CHAPTERS, score_chapter

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'game' / 'sound'
BANK = zipfile.ZipFile(ROOT / '.tools/vsco.zip')
RATE = 44100
rng = np.random.default_rng(815)
parts = {
    'vn':('Strings/Violin Section/susVib',2,-.31),
    'sp':('Strings/Violin Section/Spic',2,-.30),
    'vp':('Strings/Violin Section/Pizz',2,-.33),
    'va':('Strings/Viola Section/spic',2,.12),
    'vc':('Strings/Cello Section/spic',2,.29),
    'trem':('Strings/Viola Section/trem',2,.18),
    'solo':('Strings/Solo Violin/Arco Vib',1,-.12),
    'low':('Strings/Solo Contrabass/SusNV',2,.06),
    'leg':('Strings/Cello Section/susvib',2,.32),
    'pl':('Strings/Cello Section/pizzT',2,.24),
    'db':('Strings/Solo Contrabass/Pizz',3,.11),
    'harp':('Strings/Harp',1,-.38),
    'fl':('Woodwinds/Flute/susvib',2,-.18),
    'ft':('Woodwinds/Flute/stac',2,-.18),
    'ob':('Woodwinds/Oboe/Sus',1,.1),
    'ot':('Woodwinds/Oboe/Stacc',2,.1),
    'cl':('Woodwinds/Clarinet/susLong',2,-.07),
    'ct':('Woodwinds/Clarinet/stac',2,-.07),
    'bs':('Woodwinds/Bassoon/stac',2,.23),
    'bn':('Woodwinds/Bassoon/sus',2,.15),
    'hn':('Brass/F Horn/sus',2,-.1),
    'ht':('Brass/F Horn/stac',2,-.1),
    'tr':('Brass/Trumpet/sus',2,.2),
    'tt':('Brass/Trumpet/stac',2,.2),
    'tb':('Brass/Tenor Trombone/stac',2,.24),
    'br':('Brass/Tenor Trombone/sus',2,-.18),
    'tu':('Brass/Tuba/stac',2,.03),
    'pno':('Keys/Upright Nr1',1,.15),
    'pipes':('Keys/Organ/Loud',1,.02),
    'organ':('Keys/Organ/Quiet',1,-.16),
    'bell':('Percussion/Glock',1,.35),
    'xy':('Percussion/Xylo',1,.24),
    'mar':('Percussion/Marimba',1,.22)
}
hits = {'kick':'BDrumNewhit_v6_', 'sn':'Snare2-HitSN_v5_', 'tap':'Snare2-HitSN_v1_',
        'hat':'Tamb1-Hit_v1_', 'crash':'cymbal-crash1_mf_', 'tri':'Triangle3-Hit_v1_',
        'claves':'Claves1_', 'sleigh':'Sleighbells_', 'gong':'gongHit_',
        'log':'LogDrumLo_MedM_v2_', 'wood':'LogDrumHi_MedM_v1_', 'conga':'Conga-HitN_v2_',
        'skin':'Tumba-HitN_v3_', 'quinto':'Quinto-HitN_v1_', 'anvil':'Anvil_Hit1_v2_',
        'iron':'BrakeDrum1_Hammer_v2_', 'ride':'susCymb1-hitstick_mp_', 'chime':'BellTree_Stroke1_',
        'tenor':'tenor_mf_', 'high':'tenorH_f_'}
files = {}
for path in BANK.namelist():
    if not path.lower().endswith('.wav'): continue
    short = path.split('/',1)[1]
    folder, name = short.rsplit('/',1)
    for k,(where,v,pan) in parts.items():
        if folder != where: continue
        # Manual numbers in these recordings use C2 = 01 (open) or 122 (quiet).
        if k in ('pipes','organ'):
            if '_Man3' in name:
                num=int(name.split('_')[2].split('.')[0])
                files.setdefault(k,[]).append((num+(35 if k=='pipes' else -86),0,path))
            continue
        if k=='pno' and '_mf_' not in name: continue
        if k=='solo' and '_p.' not in name: continue
        note = re.search(r'_([A-G])(#?)(\d)', name)
        if not note: continue
        pitch = 12*(int(note[3])+(1 if k in ('harp','pno','solo') else 2))+'C D EF G A B'.index(note[1])+bool(note[2])
        vel = re.search('_v([0-9])',name)
        error = abs(int(vel[1])-v) if vel else 0
        files.setdefault(k,[]).append((pitch,error,path))
    for k,prefix in hits.items():
        if (folder=='Percussion' or '/drums/tenor/' in folder) and name.startswith(prefix):
            files.setdefault(k,[]).append((0,0,path))
    if folder=='Percussion/Timpani' and '_v3_' in name:
        files.setdefault('timp',[]).append(([42,47,50,52,55][int(name[7])-1],0,path))

@functools.lru_cache(maxsize=180)
def raw(path):
    with sf.SoundFile(io.BytesIO(BANK.read(path))) as f:
        y=f.read(int(3.5*f.samplerate),dtype='float32',always_2d=True)
        sr=f.samplerate
    if y.shape[1]==1: y=np.repeat(y,2,axis=1)
    y-=np.mean(y,axis=0)
    # Align the front of the attack, preserving a few ms of breath and bow.
    peaks=np.max(np.abs(y),axis=1)
    i=np.argmax(peaks>np.max(peaks)*.08)
    x=y[max(0,i-int(sr*.008)):]
    win=round(.052*sr)
    rms=np.sqrt(np.max(np.mean(x[:len(x)//win*win].reshape(-1,win*2)**2,axis=1)))
    return x/max(rms,.0001),sr

@functools.lru_cache(maxsize=460)
def sample(k,n,rr):
    if k=='drive':
        # A short, driven bass pulse for the forge only. Tune the upper
        # partials to the tuba and let the metal rasp die before the bass.
        t=np.arange(RATE)/RATE
        phase=2*np.pi*440*2**((n-69)/12)*t
        edge=np.exp(-11*t)
        tone=np.sin(phase+.6*edge*np.sin(phase*3.01))
        buzz=np.sin(2*phase)+.47*np.sin(3*phase)+.31*np.sin(5.01*phase)
        body=np.tanh(1.63*tone+(.52+1.23*edge)*buzz)
        y=(body+.6*np.sin(phase))*np.exp(-5.3*t)
        return np.column_stack((y,y)).astype(np.float32)
    choices=files[k]
    p,err,_=min(choices,key=lambda a:(abs(n-a[0]),a[1]))
    paths=[s for q,e,s in choices if (q,e)==(p,err)]
    x,sr=raw(paths[rr%len(paths)])
    ratio=sr/RATE*2**((n-p)/12)
    pos=np.arange(0,len(x)-1,ratio)
    result=np.empty((len(pos),2),dtype=np.float32)
    for side in range(2): result[:,side]=np.interp(pos,np.arange(len(x)),x[:,side])
    return result

def hall(x, loop, room=1.0, echo=0.0):
    # A short stereo room. Wrap the tail across the seam on looping cues only.
    size=int(.92*room*RATE)
    t=np.arange(size)/RATE
    for ch in range(2):
        impulse=rng.normal(size=size)*np.exp(-5.4*t/room)
        impulse[:int(.022*RATE)]=0
        impulse*=.145*room/np.linalg.norm(impulse)
        if echo:
            impulse[round(echo*RATE*(ch+1))]+=(.21,.13)[ch]
        for ms,weight in [(19,.09),(37,.08),(52,.072),(74,.052)]:
            impulse[int((ms+ch*3)*.001*RATE)]+=weight
        impulse[0]=1
        length=2**((len(x)+size-1).bit_length())
        y=np.fft.irfft(np.fft.rfft(x[:,ch],length)*np.fft.rfft(impulse,length),length)
        x[:,ch]=y[:len(x)]
        if loop: x[:size,ch]+=y[len(x):len(x)+size]
    return x

class Orchestra:
    def __init__(self,bpm,bars,loop=True,beats=4,room=1.0,echo=0.0):
        self.beat=60/bpm
        self.loop=loop
        self.room=room
        self.echo=echo
        self.x=np.zeros((round(RATE*self.beat*beats*bars),2),np.float32)
        self.count={}
    def add(self,k,start,n,d,gain):
        n=0 if k in hits else n
        rr=self.count.get(k,0)
        self.count[k]=rr+1
        sustained=k in ('vn','hn','fl','ob','cl','tr','leg','bn','low','br','solo','trem','pipes','organ')
        tail=.11 if sustained else (.38 if k in ('bell','harp','timp','kick','crash','db','pno','mar','gong','chime') else .09)
        size=round((d*self.beat+tail)*RATE)
        sound=sample(k,n,rr%2)[:size]
        pan=parts.get(k,('',0,0))[2]
        gain*=rng.uniform(.94,1.05)
        y=sound*np.array([gain*(1-pan),gain*(1+pan)],np.float32)
        att=min(int(.006*RATE),len(y))
        rel=min(round(tail*RATE),len(y)//2)
        y[:att]*=np.linspace(0,1,att)[:,None]
        y[-rel:]*=np.cos(np.linspace(0,np.pi/2,rel))[:,None]**2
        a=round((start*self.beat+rng.uniform(-.005,.005)-(.022 if sustained else 0))*RATE)
        a=a%len(self.x) if self.loop else max(0,a)
        count=min(len(y),len(self.x)-a)
        if count<=0: return
        self.x[a:a+count]+=y[:count]
        if self.loop and count<len(y): self.x[:len(y)-count]+=y[count:]
    def export(self,name,level):
        x=hall(self.x,self.loop,self.room,self.echo)
        if not self.loop:
            x[-RATE:]*=np.linspace(1,0,RATE)[:,None]
            x[:180]*=np.linspace(0,1,180)[:,None]
        x*=level/np.sqrt(np.mean(x*x))
        x=.92*np.tanh(x/.92)
        print(name,round(len(x)/RATE,2),'s, RMS',round(20*np.log10(np.sqrt(np.mean(x*x))),1),'dB',flush=True)
        with sf.SoundFile(OUT/(name+'.ogg'),'w',RATE,2,format='OGG',subtype='VORBIS') as f:
            for j in range(0,len(x),8192): f.write(x[j:j+8192])


# Eight pulses per bar, uppercase in octave 4, lowercase in octave 5.
# B is Bb, x is C#5, X is C#4, p is the A below middle C.
pitches=dict(zip('CDEFGABcdefgabxXpq',[60,62,64,65,67,69,70,72,74,76,77,79,81,82,73,61,57,58]))
chords={
 'd':(38,45,53,57,62),'b':(34,41,53,58,62),'g':(31,38,50,58,62),
 'F':(41,48,53,57,60),'C':(36,43,52,55,60),'A':(33,40,52,57,61),
 'a':(33,40,52,57,60),'G':(31,38,50,59,62),'D':(38,45,54,57,62),
 'e':(40,47,52,55,59),'E':(40,47,52,56,59)
}

# Hand-written themes with a recurring short-short-long call and changing replies.
themes={
 'banner':('dbFCgbAd', 'D.AA-dcA B-F.D-FG Ac-f-ecA G--EC.DE G.BB-dBG F--DF.AB x-e-dxAE D---.pCE'),
 'cliff': ('gbFdgbAA', 'G-D.B-AG F--D.FAB c--Ac-fc d--A.FED G--DG.AB d-f-d-BA x-A.Ex-A e--xA.GE'),
 'forge': ('ddbgFdAA', 'D.DFA-D. F.AD.d-A B.BdF-B. G-DB.GAB c.cAf-c. d--A.FDA x.xAe-x. A-GE-X.p'),
 'battle':('ddgbdCAA', 'D.D.DA-F D-FA.d.A G.G.DGBG B-DF-B.F d.A.FDdA c-GEc-dc x.A.EAxE A--GEX.p'),
 'sun':   ('FCbdgFCA', 'c--A.FGA G.EG-cde f-dB.FAB A-FAD--- B-d-g-fd c-AcF-GA G-cE-GcE A-x-e-xA'),
 'night': ('bgdAFCgA', 'B--A.FDB G-DG-BAG F-AD-FAd x--A.EAx c--Ad-fe G-EGc--G B--dB-GD A--xA.EX'),
 'win':   ('bCAD', 'F.ABd-fd e-c.G-EG A-x-e-Ax d-------'),
 'loss':  ('gbAd', 'B--G.DGB F--D.BAF E--A-GEX D-------')
}
# The title, boss battle and result stings remain separate from the regional scores.
common={
 'title':(126,0,'banner sun night banner','hn ob vn tr'),
 'boss':(154,-2,'battle forge cliff battle','tr hn vn tr'),
 'victory':(138,0,'win','tr'), 'loss':(101,0,'loss','ob')
}
cues = [*common, *(f'snow{i}' for i in range(len(CHAPTERS)))]
attacks={'vn':'sp','ob':'ot','tr':'tt','hn':'ht'}

def arrange(name):
    if name not in cues: raise ValueError(name)
    if name.startswith('snow'):
        index=int(name[4:])
        # Make partial renders match a full build, including humanization and room.
        local = np.random.default_rng(8145 + index)
        previous = rng.bit_generator.state
        try:
            rng.bit_generator.state = local.bit_generator.state
            return score_chapter(index, Orchestra)
        finally:
            rng.bit_generator.state = previous
    bpm,key,form,leads=common[name]
    brief=name in ('victory','loss')
    heavy=name=='boss'
    total=4 if brief else 32
    base=Orchestra(bpm,total,not brief)
    for part,(section,lead) in enumerate(zip(form.split(),leads.split())):
        harmony,lines=themes[section]
        assert len(harmony)==len(lines.split())
        for bar,(ch,line) in enumerate(zip(harmony,lines.split())):
            assert len(line)==8,(section,line)
            p=part*32+4*bar
            root,fifth,lo,mid,hi=[v+key for v in chords[ch]]
            def play(k,t,n,d,g): base.add(k,p+t,n,d,g)
            def drum(k,t,g,d=.55): play(k,t,0,d,g)
            closing=brief and bar==3
            # A bright solo voice cuts across the offbeat string figures.
            for j,token in enumerate(line):
                if token in '.-': continue
                span=1
                while j+span<8 and line[j+span]=='-': span+=1
                n=pitches[token]+key
                at=.5*j
                dur=span*.5-(.085 if span==1 else .043)
                voice=attacks[lead] if span==1 else lead
                amp=(1 if j in (0,4) else .83)*(.88 if lead in ('tr','ob') else 1)
                play(voice,at,n,dur,amp)
                if span>1: play('sp' if lead!='vn' else 'ft',at,n,.34,.25)
                if part==3 or name in ('boss','victory'):
                    play('vn' if span>1 else 'sp',at,n,dur,.52)
                    if n>=66: play('hn' if span>1 else 'ht',at,n-12,dur,.43)
                if j==0 or (token.islower() and span>1):
                    play('bell',at,n+12,1.05,.116)
            if closing:
                for i,n in enumerate([root+12,lo,mid,hi]):
                    play('leg' if i<2 else 'vn',0,n,3.8,.47)
                    play('harp',i*.11,n+12,2.4,.43)
                if name=='victory': drum('crash',0,.55,3)
                continue
            # Contrabass and cello articulate the low end. A bassoon answers the pizzicato.
            for t,n,g in [(0,root,.73),(2,fifth,.55)]:
                play('db',t,n,1.3,g)
                play('pl' if part==2 else 'vc',t,n+12,.64,.65)
                if bar%2==1: play('bs',t,n+12,.62,.32)
            play('leg',0,root+12,3.48,.33)
            play('hn',.05,mid,2.75,.28)
            if bar in (1,3,7):
                for i,v in enumerate([lo,mid,hi]): play('harp',2.5+i*.5,v+12,1.24,.32)
            for i,t in enumerate([.5,1.5,2.5,3.5] if not heavy else [.5,1.25,2.5,3,3.5]):
                play('va',t,mid,.39,.3 if i%2==0 else .235)
                play('sp',t,[hi,lo+12][i%2],.36,.32)
            if part==1 or part==3:
                for i,n in enumerate([lo,mid,hi,mid]): play('vn',i,n+12,.92,.19)
            if name!='loss':
                drum('kick',0,.65,1.64)
                drum('sn',1,.26)
                drum('sn',3,.34)
                if heavy or part==3: drum('kick',2.5,.51,1.11)
                for i in range(4): drum('hat',i+.5,.105 if i%2 else .16)
                if bar==0:
                    drum('crash',0,.42,3.4)
                    drum('tri',.5,.17,2)
                if bar%4==3:
                    for j in range(4): drum('tap',3+.25*j,.135+.063*j)
            if heavy:
                scale=.6
                for j,n in enumerate([root,fifth,root,mid-12,root,fifth,lo,fifth]):
                    play('vc',j*.5,n+12,.39,scale*(.52 if j%2==0 else .34))
                for t in (0,1.5,2.5):
                    play('tb',t,root+12,.66,.58*scale)
                    play('ht',t,hi,.45,.47*scale)
                    drum('kick',t,.51*scale,1)
                for t in (1,3): drum('sn',t,.55*scale,1)
                for j in range(4 if bar%2 else 2):
                    drum('tap',3+j*.25,(.18+j*.08)*scale,.47)
                if bar%2==0: drum('crash',0,.34*scale,2.6)
                for t,n in [(0,root+12),(2,fifth+12)]: play('timp',t,n,1.74,.64*scale)
                for j,n in enumerate([hi,mid,lo,mid]):
                    play('sp',2+j*.5,n+12,.42,.38*scale)
    base.export(name,.142 if name!='loss' else .115)

if __name__=='__main__':
    for cue in (sys.argv[1:] or cues): arrange(cue)
