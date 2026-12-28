"""Preview the current game files with the same crossfade gains as audio.gd."""
from pathlib import Path
import numpy as np
import soundfile as sf

root=Path(__file__).resolve().parents[1]
src=root/'game'/'sound'
from_score=['title','snow0','snow1','snow2','snow3','snow4','boss','victory','loss']
clips=[]
chapters=[]
for name in from_score:
    x,sr=sf.read(src/(name+'.ogg'))
    assert sr==44100 and np.isfinite(x).all()
    if name.startswith('snow'):
        y,rate=sf.read(src/(name.replace('snow','siege')+'.ogg'))
        assert rate==sr and x.shape==y.shape
        amount=np.clip((np.arange(len(x))/sr-5)/2,0,1)[:,None]
        x=(x*(.75-.13*amount)+y*(.55*amount))/.75
    print(name,len(x),round(float(np.max(abs(x))),3),round(float(np.mean(x*x)**.5),4))
    def excerpt(seconds):
        y=x[:sr*seconds].copy()
        f=int(sr*.56)
        y[:500]*=np.linspace(.0,1,500)[:,None]
        y[-f:]*=np.linspace(1,.0,f)[:,None]
        return y
    clips.append(excerpt(14))
    if name.startswith('snow'):
        chapters.append(excerpt(12))

for name,tracks in [('orchestra',clips),('chapters',chapters)]:
    audio=np.concatenate(tracks)
    target=root/'docs'/'screens'/(name+'.mp3')
    sf.write(target,.89*audio/np.max(abs(audio)),sr,bitrate_mode='VARIABLE',compression_level=.12)
    print(target,round(len(audio)/sr,2),'seconds')
