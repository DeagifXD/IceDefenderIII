"""Procedural spell and mint effects. Dependencies: numpy, soundfile."""
import numpy as np
import soundfile as sf
from pathlib import Path
out=Path(__file__).resolve().parents[1]/'game'/'sound'
rng=np.random.default_rng(718)
rate=32000
t=np.arange(rate*3)/rate
tau=2*np.pi
def wave(f): return np.sin(tau*f*t)
def noise(width):
    return np.convolve(rng.normal(size=len(t)),np.ones(width)/width**.5,mode='same')
def impact(f,fall,attack=.005):
    return np.minimum(t/attack,1)*np.exp(-fall*t)*(wave(f)+.42*wave(2.011*f)+.15*wave(4.05*f))
def delay(x,d):
    shift=int(rate*d)
    return np.pad(x,(shift,0))[:len(t)]
def save(name,x,duration,level=.58):
    stereo=np.column_stack([x+.2*delay(x,.108),.92*delay(x,.004)+.22*delay(x,.171)])[:int(rate*duration)]
    stereo*=np.minimum(1,(np.arange(len(stereo))[::-1]/(.09*rate)))[:,None]
    stereo*=level/np.max(np.abs(stereo))
    with sf.SoundFile(out/(name+'.ogg'),'w',rate,2,format='OGG',subtype='VORBIS') as f:
        for i in range(0,len(stereo),8192): f.write(stereo[i:i+8192])
import sys
if '--tactics' in sys.argv:
    rush=noise(34)*np.minimum(t*17,1)*np.exp(-4*t)
    rotor=np.sin(tau*(80*t+140*t*t))*(1+.5*wave(39))*np.exp(-6*t)
    save('launch',rotor+.6*rush,.67,.35)
    save('wing',rush+delay(rush,.33)+.3*impact(61,4,.09),1.08,.59)
    save('frost',(noise(13)+noise(3)*.36)*np.minimum(t*21,1)*np.exp(-3*t)+.3*impact(640,4,.12),.96,.4)
    save('zap',np.tanh(4*wave(1000/(1+t*13))+.85*noise(2))*np.exp(-18*t),.31,.25)
    save('burst',impact(53,3)+.51*impact(79,4)+.88*noise(63)*np.exp(-3*t)+.65*noise(6)*np.exp(-12*t),1.74,.84)
    sys.exit(0)
save('coin',impact(1460,16)+.54*delay(impact(2220,12),.055),.48,.31)
gust=(noise(18)+.38*noise(2))*(1-np.exp(-6*t))*np.exp(-1.44*t)
shards=sum(delay(impact(rng.uniform(1160,3340),6),rng.uniform(.016,.72)) for _ in range(17))
save('blizzard',.66*gust+.22*shards+.31*impact(161,2,.15),2.37)
blast=(.43*noise(52)+.21*noise(7)+np.sin(tau*(39*t+5*(1-np.exp(-24*t)))))*np.exp(-4.4*t)*np.minimum(1,t*290)
save('barrage',sum(delay(blast,j*.126)*(.88+.16*np.cos(j)) for j in range(7)),2.4,.79)
save('barrier',impact(119,2.7)+.58*impact(358,1.9,.1)+.45*impact(1080,2.5,.18)+gust*.15,2)
save('timewarp',np.sin(tau*286*np.log(1+2*t))*(1-np.exp(-60*t))*np.exp(-1.82*t)+.36*delay(impact(450,14),.42)+.29*delay(impact(360,16),1.04),2.4)
save('repair',impact(640,3,.1)+impact(960,3,.21)*.54+.5*delay(impact(1270,4,.09),.2)+.2*gust,1.76)
