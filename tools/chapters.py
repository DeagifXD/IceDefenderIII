"""Five original, independently orchestrated battle loops.

Each written character occupies an eighth note. A dash extends the preceding
note, a dot is a rest. Uppercase is the lower octave of each local scale.
Each pair of tracks shares a bar clock, even when the time signature changes.
"""
from dataclasses import dataclass


@dataclass(frozen=True)
class Chapter:
    bpm: int       # quarter notes per minute
    meter: int     # eighth notes per measure
    room: float
    notes: dict
    sections: tuple
    arrange: object
    levels: tuple


def scale(letters, pitches, **accidentals):
    low = dict(zip(letters, pitches, strict=True))
    return low | {key.lower(): n+12 for key,n in low.items()} | accidentals


def melody(notes, line):
    for i, key in enumerate(line):
        if key in '.-':
            continue
        end = i+1
        while end < len(line) and line[end] == '-':
            end += 1
        yield i, notes[key], end-i


def triad(symbol):
    # Keep roots centered on C2 and the compact upper voices in the midrange.
    root = {'F':41, 'G':31, 'A':33, 'B':35, 'C':36, 'D':38, 'E':40}[symbol[0]]
    root += int('#' in symbol) - int('b' in symbol)
    third = 3 if symbol.endswith('m') else 4
    return root, root+7, root+12, root+12+third, root+19


def score_chapter(index, orchestra):
    chapter = CHAPTERS[index]
    beats = chapter.meter/2
    score = []
    for section, (chords, phrase) in enumerate(chapter.sections):
        for bar, (symbol, line) in enumerate(zip(chords.split(), phrase.split(), strict=True)):
            assert len(line) == chapter.meter, (index, section, bar, line)
            score.append((section, bar, triad(symbol), list(melody(chapter.notes, line))))
    def layer():
        return orchestra(chapter.bpm, len(score), beats=beats, room=chapter.room,
                         echo=30/chapter.bpm if index==1 else 0)
    base, rush = layer(), layer()
    for number, (section, bar, chord, tune) in enumerate(score):
        def play(key, step, pitch, length, volume):
            base.add(key, number*beats+step/2, pitch, length/2, volume)
        def reply(key, step, pitch, length, volume):
            rush.add(key, number*beats+step/2, pitch, length/2, volume)
        chapter.arrange(section, bar, chord, tune, play, reply)
    base.export('snow'+str(index), chapter.levels[0])
    rush.export('siege'+str(index), chapter.levels[1])


# I. Snow frontier. A skipping D major rondo. The sleigh bells and
# little octave answers stay clear of the flute's longer notes.
SKATES = (
    'D A Bm G D Em A D',
    'A.df-e.d C-e.A-BC d.fA-B.d g-fed-B. A.df-a.f e-BG-E.G A-Ce-AeC d---.FGA')


def frontier(s, b, chord, tune, play, reply):
    root, fifth, low, third, top = chord
    for i,n,d in tune:
        t = i + (.115 if i%2 else 0)
        accent = .97 if i%4==0 else .8
        if s==2:
            play('xy',t,n+12,1.3,accent*.69)
            if d>1:
                play('fl',t,n,d-.12,.62)
        else:
            play('ft' if d==1 else 'fl',t,n,d-.16,accent)
        if i==0 or d>1 or (s==3 and i%2==0):
            play('bell',t,n+12,1.45,.29 if s!=2 else .16)
        if i%2==0 or d>1:
            reply('vp',t,n-12,1.1,.64)
    for i,n in [(0,root),(4,fifth)]:
        play('db',i,n,2.4,.74 if i==0 else .58)
        play('pl',i,n+12,1.25,.39)
    for i in ([2,6] if s!=1 else [1.12,3.12,6]):
        play('vp',i,third+12,.8,.42)
        play('vp',i+.05,top+12,.82,.4)
    if b%2==1:
        for i,n in enumerate([low,third,top]):
            play('xy',5.1+i,n+24,.84,.24+.05*i)
    if b%4==0:
        play('tri',0,0,3,.12)
    for i in ([0,4] if s==2 else [0,2,4,6]):
        play('sleigh',i,0,1.25,.21 if i%4 else .135)
    # A second team of plucked strings races under the refrain.
    for i,n in enumerate([low,top,third,top,low,third,top,third]):
        reply('pl',i+.1*(i%2),n,1,.62 if i%2==0 else .42)
        if i%2:
            reply('xy',i+.1,n+24,.8,.26)
    for i in (0,3.1,4,6):
        reply('hat',i,0,1,.32 if i%2==0 else .19)
    if b%4==3:
        reply('tri',6,0,3,.24)


ICE = Chapter(128, 8, .78, scale('DEFGABC', [62,64,66,67,69,71,73]), (
    SKATES,
    ('G D Em A G Bm Em A',
     'B-g-f-ed A-f-e-dA G-B-dBGE C-e.A-BC B-dg-b-g f-edB-FA GBA.G-EG A---.eCA'),
    ('Bm F#m G D Em Bm G A',
     'd.FB-dB. A.CF-A.C B.dg-fdB A--F.DFA G.BE-GB. F.Bd-f.d g-fed-BG e--C.ABC'),
    SKATES), frontier, (.14,.105))


# II. Canyon. Two large beats per bar. The horn leaves space for its
# reflections and a cello response. X is the raised seventh in G minor.
CALL = (
    'Gm Eb Bb F Cm Gm D D',
    'D--g-a b---ag F--D-B C---.D E--g-E D---BA A-Xa-X D---.D')
RIDGE = (
    'Gm Bb Eb F Gm Cm D Gm',
    'G--D-G B--D-F g--b-g a--FC- D--g-D C---BA D-Xa-X g-----')


def canyon(s, b, chord, tune, play, reply):
    root, fifth, low, third, top = chord
    for i,n,d in tune:
        if s in (1,3):
            play('leg' if d>1 else 'vc',i,n,d-.08,1.08)
            if d>=3:
                play('hn',i+.07,top,2.7,.32)
        else:
            play('hn' if d>1 else 'ht',i,n,d-.14,1.0 if i%3==0 else .81)
            if s>=4 and n>=48:
                play('leg',i,n-12,d-.05,.6)
        if d>=2:
            reply('ht',i,n,.85,.39)
    play('low',0,root,5.55,.47)
    for i,n in enumerate([low,top,third,low,third,top]):
        if i in (0,3) or s not in (0,3) or b%2:
            play('vc',i,n,.91,.49 if i%3==0 else .28)
    if b%2==1 and s!=3:
        play('hn',3.04,third,2.45,.32)
    play('timp',0,low,3.8,.79)
    if b%4 in (0,2):
        play('tenor',0,0,1.8,.54)
        play('high',2,0,1,.34)
    if b%2==0:
        play('timp',3,top,2.3,.46)
    else:
        play('tenor',3,0,1.25,.61)
        play('tenor',5,0,.8,.39)
    if b==7:
        for i in range(4):
            play('timp',4+i*.5,low,.96,.2+i*.085)
    # Gallop and staggered calls, without a backbeat.
    for i in (0,2,3,5):
        reply('tenor' if i%3==0 else 'high',i,0,1.6,.78 if i%3==0 else .51)
        reply('vc',i,low if i%3==0 else top,.93,.54)
    for i,n in [(0,third),(3,top)]:
        reply('hn',i,n,2.56,.51)
        reply('timp',i,low if i==0 else fifth+12,2.7,.63)
    if b%4==3:
        for i in range(6):
            reply('high',3+i*.5,0,.76,.14+.058*i)


PASS = Chapter(144, 6, 1.56, scale('GABCDEF',[55,57,58,60,62,63,65],X=66), (
    CALL, RIDGE,
    ('Eb F Gm Bb Cm Eb D D',
     'b--g-E a--F-C D-g-bg F---D- E--C-G B-E-g- a--X-D X-AD-X'),
    ('Cm Eb Gm F Eb Cm D D',
     'C-D-EC B--GB- D-G-BD C---A- B--E-D C--G-E D--A-X D---.D'),
    CALL,
    ('Gm Bb Eb F Gm Cm Eb D',
     'G--D-G B--D-F g--b-g a--FC- D--g-D C---BA G-B-E- D--X-A')
    ), canyon, (.144,.111))

# III. Night forest. The rests are part of the hook. The two mallets
# interlock with a low reed line, then a clarinet steals the theme.
TRACKS = (
    'Am Am Dm E Am F Dm E',
    'A.CE-.DC .BE-A.C. D.Fa-.GF .EX-B.E. A.CE-.DC .Fa-G.FE D.FD-.CB .BW-.EX.')


def forest(s, b, chord, tune, play, reply):
    root, fifth, low, third, top = chord
    for i,n,d in tune:
        if s in (0,2):
            play('mar',i,n+12,1.15+d*.38,1.04 if i%2==0 else .92)
            if d>1 or s==2:
                play('ct' if d==1 else 'cl',i+.04,n,d-.18,.55)
        else:
            play('cl' if d>1 else 'ct',i,n+(12 if s==1 else 0),d-.12,.87)
            play('mar',i,n+12,1.5,.51)
        if d>1 or i==0:
            reply('bn' if d>1 else 'bs',i,n-12,d-.19,.52)
    if s==2:
        play('bn',0,low,3.8,.6)
        play('bn',4,top,2.4,.51)
    else:
        for i,n in [(0,low),(2.5,top),(4,third),(7,top)]:
            play('bs',i,n,1.05,.64 if i%4==0 else .46)
    for i,n in [(0,low),(3,top),(5,third)]:
        play('mar',i,n,2.4,.85 if i==0 else .55)
    if b%2:
        play('log',1.5,0,.7,.31)
        play('wood',6.5,0,.72,.24)
    else:
        play('log',0,0,1.1,.42)
        play('wood',5,0,.85,.29)
    if s!=2:
        play('claves',3,0,.52,.16)
        play('claves',6,0,.52,.18)
    # A hand-drum conversation across the gaps in the melody.
    for i,k,g in [(0,'skin',.67),(1.5,'quinto',.4),(2,'conga',.48),
                  (3.5,'skin',.51),(5,'conga',.58),(6.5,'quinto',.35),(7,'conga',.42)]:
        reply(k,i,0,1.24,g)
    for i,n in enumerate([third,top,low+12,top]):
        reply('mar',.5+2*i,n+12,1.21,.46 if i%2==0 else .34)
    if b%2==1:
        reply('cl',4,top+12,2.65,.32)
    if b%4==3:
        for i in range(5):
            reply('wood' if i%2 else 'log',5.5+i*.5,0,.69,.19+i*.06)


PINES = Chapter(112, 8, .64, scale('ABCDEFG',[57,59,60,62,64,65,67],X=68,W=56,Y=63,Z=66), (
    TRACKS,
    ('C G Am Em F Dm B E',
     'E-G.C-ED .BG-D.B. E-a.E-DC .BG-E.BD F-a.C-FE .DF-A.D. Y-B.Y-ZY E--.B.X.'),
    ('Dm Am E Am Dm F E E',
     '.DF.a-GF E.C-.BA. .EB.X-ED C.A-.EC. .DF.a-GF a.F-.EC. B.XE-.DB .EW-B.X.'),
    TRACKS), forest, (.145,.105))


# IV. The forge. A hammer pattern in 3+3+2 against a square snare.
# The semitone between the tonic and the second drives the brass riff.
HAMMER = (
    'Em F Em C Am F Em B',
    'E.EG-.B. F.FA-.C. B--G.E.G C--B.G-. A.AC-.e. C--A.F-A B.GE-.FE X--B-.X.')
PRESS = (
    'Em Em F Dm Em C F B',
    'E-.B.GE. E-.e.DB. F-.C.AF. A-.D.CA. G-.B.eD. C-.G.EG. A-.C.FA. B--.X-B.')


def fortress(s, b, chord, tune, play, reply):
    root, fifth, low, third, top = chord
    half_time = s==2
    for i,n,d in tune:
        if s in (0,2,4):
            play('br' if d>1 else 'tb',i,n-12,d-.13,.94)
        if s in (1,3,4) or b in (3,7):
            play('tr' if d>1 else 'tt',i,n,d-.12,.78 if s!=4 else .61)
        if i in (0,3,6):
            reply('tt',i,n,.85,.53)
    strikes = [0,4] if half_time else [0,3,6]
    for i in strikes:
        play('tu',i,root,1.52,.64)
        play('kick',i,0,1.98,1.09 if i==0 else .88)
        if s!=0 or b%2:
            play('tb',i,top,.89,.34)
    for i in range(8):
        if i in strikes:
            play('drive',i,root,1.15,.84)
        elif not half_time and (i!=7 or b%2):
            play('drive',i,root if i%2 else fifth,.61,.41)
    if b%2==0:
        play('anvil',0,0,1.7,.62)
        play('iron',3,0,1.1,.39)
    else:
        play('iron',3,0,1.2,.5)
        play('anvil',6,0,1.2,.43)
    if s!=2:
        for i in (2,6):
            play('sn',i,0,1.15,.72)
    else:
        play('sn',4,0,1.5,.86)
        play('br',0,third,5.75,.34)
    if b in (0,4) and s!=0:
        play('crash',0,0,4.7,.27)
    # Ratcheting metal and bass brass lock to the hammer on the rush layer.
    for i in range(8):
        reply('ride',i,0,1,.19 if i%2 else .29)
        if i in (0,1,3,5,6):
            reply('drive',i+.5,root if i%2 else fifth,.49,.5)
        if i not in (2,5):
            reply('tu',i,root if i in (0,3,6) else fifth,.81,.54)
        if i in (0,3,6):
            reply('tb',i,third,1,.62)
            reply('kick',i+.04,0,1.31,.45)
    for i in (2,6):
        reply('sn',i,0,1.2,.51)
        reply('tap',i+.51,0,.54,.19)
    if b%4==3:
        for i in range(6):
            reply('sn' if i>3 else 'tap',5+i*.5,0,.7,.21+i*.054)
    if b%4==0:
        reply('crash',0,0,5,.36)


IRON = Chapter(152, 8, .69, scale('EFGABCD',[64,65,67,69,71,72,74],X=75), (
    HAMMER, PRESS,
    ('Am C Em Em F Dm B B',
     'A---.EGA C---.BAG B---.GEB e--D.BG. A---.FAC D--C.A-F B-.X-.B. X--.B-X.'),
    PRESS,
    ('Em F Em C Am F B B',
     'E.EG-.B. F.FA-.C. B--G.E.G C--B.G-. A.AC-.e. C--A.F-A B--X-.B. X-.B.X-.')
    ), fortress, (.14,.105))


# V. Heart of the city. Cathedral waltz in C minor with a turn to
# C major before the final ascent. X = B natural, Y = E natural, Z = A natural.
CROWN = (
    'Cm Ab Eb Bb Fm Cm G G',
    'c--GEd c---BA B--GEB d--cBF A--FEF G--ECD X-G-D- X---G-')
WINDOWS = (
    'Ab Bb Cm Cm Ab Fm G Cm',
    'E-G-c- F-B-d- e--dcG E---.F A-c-e- f--ecA G-Xd-X c-----')


def citadel(s, b, chord, tune, play, reply):
    root, fifth, low, third, top = chord
    for i,n,d in tune:
        if s in (0,3,5):
            play('pipes',i,n,d-.08,.78 if d>=2 else .65)
            play('pno',i,n,1.44,.52)
        if s in (1,2,4,5):
            play('solo' if s==2 else 'vn',i,n,d-.06,.9 if d>1 else .73)
            if d>1:
                play('organ',i,n-12,d,.37)
        if d>=2:
            reply('sp',i,n,1.31,.45)
            reply('harp',i,n+12,2.4,.51)
    if s!=2:
        play('organ',0,low,5.75,.48)
    play('pno',0,root,4.36,.74)
    play('pno',0,low,2.61,.46)
    # Flowing broken chords spread from piano to harp.
    rising = [low,top,third+12,low+12,top,third]
    falling = [top+12,third+12,low+12,top,third,top]
    for i,n in enumerate(falling if s in (2,4) and b%2 else rising):
        play('harp' if s in (1,4) else 'pno',i,n,1.55,.47 if i%2==0 else .36)
    if s in (1,3,5):
        for i in [2,4]:
            play('organ',i,third,1.49,.33)
            play('organ',i,top,1.41,.29)
    if b==0 and s in (0,3,5):
        play('chime',0,0,4,.13)
    if b%4==3:
        for j,n in enumerate([low,third,top,low+12,third+12,top+12]):
            play('harp',3+j*.5,n,2.2,.26+j*.037)
    # A viola tremolo and fast, divided violin figures build the final wave.
    reply('trem',0,top,5.75,.51)
    reply('pipes',0,low,3.8,.47)
    reply('pno',0,root,3.2,.72)
    if b%4==0:
        reply('gong',0,0,5.8,.35)
    for j in range(12):
        n = [low+12,third+12,top+12,third+12][j%4]
        reply('sp',j*.5,n,.53,.45 if j%4==0 else .25)
    for i in [2,4]:
        reply('pno',i,top,1.53,.5)
        reply('pipes',i,third+12,1.45,.31)


HEART = Chapter(144, 6, 1.87, scale('CDEFGAB',[60,62,63,65,67,68,70],X=71,Y=64,y=76,Z=69), (
    CROWN, WINDOWS,
    ('Fm Bb Eb Ab Fm Dm G G',
     'F-A-GF D-F-B- G-B-ed c--BAG A-F-CA F-D-FZ G--DX- d--cXG'),
    ('C G Am Em F C Dm G',
     'c--GYd X--GDG Z-c-y- G--YDG F-Z-c- y--dcG F-Zd-c X---G-'),
    CROWN,
    ('Ab Bb Cm Cm Ab Fm G G',
     'E-G-c- F-B-d- e--dcG E---.F A-c-e- f--ecA G-X-d- g--fdX')
    ), citadel, (.142,.106))


CHAPTERS = (ICE, PASS, PINES, IRON, HEART)

