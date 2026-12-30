# Cuts the filmed scenes together, frame by frame, with titles, fades and sound. Called by make.sh.
import re,subprocess,sys
F=sys.argv[1]+'/'; OUT=sys.argv[2]
cuts={} # scene -> (film, first picture, last picture), as the game printed them
for t in 'hero jump park grove street fight rockets scope close'.split():
    for m in re.finditer(r'^CUT (\w+) (\d+) (\d+)',open(F+t+'.log').read(),re.M): cuts[m[1]]=(t,int(m[2]),int(m[3]))
# name, skip at the start, frames to use (0 all)
plan=[('close',0,320),('open',2,164),('leap',0,0),('land',0,0),('grove',0,0),('bridge',0,336),('ahead',2,204),('street',2,0),('burst',0,0),('hit',2,0),('shield',2,0),('answer',0,0),('aim',0,0),('launch',2,0),('impact',3,0),('perch',2,0),('scope',0,0),('hero',2,0)]
seq=[]
# loudness of each scene by hand, in dB: footsteps must not be as loud as rockets
GAIN=dict(close=-3,open=-2,leap=-2,land=0,grove=-7,bridge=-7,ahead=-7,street=-6,burst=-7,hit=-7,shield=-7,answer=-7,aim=-1,launch=-3,impact=-1,perch=-3,scope=-3,hero=-3)
LIFT=6.0 # everything louder by this, then a limiter
for n,s,k in plan:
    t,a,b=cuts[n]; a+=s; L=b-a+1
    if k: L=min(L,k)
    seq.append([n,t,a,L])
seq[-1][3]=min(seq[-1][3],3600-sum(q[3] for q in seq[:-1])); total=sum(q[3] for q in seq)
inp=[];fc='';names=''
for i,(n,t,a,L) in enumerate(seq):
    inp+=['-i',F+t+'.avi']
    fc+=f'[{i}:v]trim=start_frame={a}:end_frame={a+L},setpts=PTS-STARTPTS,scale=in_range=full:out_range=tv:in_color_matrix=bt601:out_color_matrix=bt709,format=yuv420p,setsar=1[v{i}];'
    fc+=f'[{i}:a]atrim=start={a/60:.6f}:end={(a+L)/60:.6f},asetpts=PTS-STARTPTS,volume={GAIN[n]}dB,afade=t=in:d=0.02,afade=t=out:st={L/60-0.03:.4f}:d=0.03[a{i}];'; names+=f'[v{i}][a{i}]'
N=len(seq); e0=(total-seq[-1][3])/60; end=total/60
fc+=f'{names}concat=n={N}:v=1:a=1[vv][aa];'
fc+=f'[{N}:v]format=rgba,fade=t=in:st=0.7:d=0.6:alpha=1,fade=t=out:st=4.5:d=0.5:alpha=1[o1];[{N+1}:v]format=rgba,fade=t=in:st={e0+0.7:.3f}:d=0.6:alpha=1[o2];'
fc+=f"[vv][o1]overlay=enable='lt(t,5.2)':format=auto[w1];[w1][o2]overlay=enable='gte(t,{e0:.3f})':format=auto,fade=t=in:d=0.5,fade=t=out:st={end-0.7:.3f}:d=0.7,format=yuv420p[V];"
fc+=f'[aa]afade=t=in:d=0.4,afade=t=out:st={end-0.9:.3f}:d=0.9,volume={LIFT}dB,alimiter=limit=0.72:attack=3:release=120:level=false,aresample=48000[A]'
cmd=['ffmpeg','-v','error','-stats','-y',*inp,'-loop','1','-framerate','60','-t',str(end),'-i',F+'t_open.png','-loop','1','-framerate','60','-t',str(end),'-i',F+'t_end.png','-filter_complex',fc,'-map','[V]','-map','[A]','-r','60','-frames:v',str(total),'-c:v','libx264','-preset','slow','-crf','15','-profile:v','high','-g','30','-bf','2','-colorspace','bt709','-color_primaries','bt709','-color_trc','bt709','-color_range','tv','-c:a','aac','-b:a','384k','-ac','2','-movflags','+faststart',OUT]
p=0
for n,t,a,L in seq: print(f'{p/60:6.2f}  {n:8s} {L/60:.2f}s'); p+=L
print('total',end); sys.exit(subprocess.call(cmd))
