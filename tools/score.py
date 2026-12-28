"""Original score and effects for Ice Defender III. Python + numpy + soundfile."""
import numpy as np, soundfile as sf
from pathlib import Path
out=Path(__file__).resolve().parents[1]/'game'/'sound'
R=32000
rng=np.random.default_rng(243)
tau=2*np.pi
def clock(d): return np.arange(round(R*d))/R
def hz(n): return 440*2**((n-69)/12)
def env(t,atk,rel): return np.minimum(1,t/atk)*np.minimum(1,(t[-1]-t)/rel)
def noise(t,width=1):
    x=rng.normal(size=len(t))
    return np.convolve(x,np.ones(width)/width**.5,mode='same')
def write(name,x,level=.77):
    if x.ndim==1: x=np.column_stack((x,x))
    x=x*level/max(.0001,abs(x).max())
    with sf.SoundFile(out/(name+'.ogg'),'w',R,2,format='OGG',subtype='VORBIS') as stream:
        for i in range(0,len(x),8192): stream.write(x[i:i+8192])
def effects():
    for name,f,end,d,n,a in [('pick',610,1050,.11,0,.22),('tap',440,280,.1,.15,.2),('build',180,630,.38,.23,.45),('upgrade',420,1290,.6,.03,.48),('shot',186,53,.17,.52,.4),('ice',1300,395,.32,.13,.29),('boom',105,25,.84,1.55,.75),('crack',235,50,.47,1.2,.69),('magic',540,980,.44,.05,.39),('hit',125,54,.19,.86,.34),('alarm',285,530,1.32,.03,.44),('jet',168,90,1.25,2.1,.3)]:
        t=clock(d);p=tau*(f*t+(end-f)*t*t/(2*d))
        x=(np.sin(p)+.29*np.sin(p*2.003)+n*noise(t,22 if name in ['boom','jet','hit'] else 4))*np.exp(-3.8*t/d)
        if name=='alarm': x=(np.sin(p)+.35*np.sin(1.51*p))*np.sin(tau*t/d)**2
        if name=='jet': x*=np.sin(np.pi*t/d)
        write(name,x*env(t,.004,.06),a)
    t=clock(18)
    x=noise(t,160)*(.38+.13*np.sin(tau*t/6)+.17*np.sin(tau*t/9))+.13*noise(t,23)
    write('wind',x*env(t,.36,.39),.26)
if __name__ == '__main__':
    effects()
    from orchestra import arrange, cues
    for name in cues:
        arrange(name)
