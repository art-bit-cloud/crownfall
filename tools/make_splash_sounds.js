// Makes the three sounds of a foot in shallow water: filtered noise and a few bubbles. Usage: node tools/make_splash_sounds.js
const fs = require('fs');
function wav(name,seed){let r=seed;const rnd=()=>{r=(r*16807)%2147483647;return r/2147483647};const sr=44100,n=Math.floor(sr*0.42),o=new Float64Array(n);let lp=0,lp2=0,hp=0;
const bub=[...Array(6)].map(()=>({t:0.02+rnd()*0.2,f:380+rnd()*900,d:0.025+rnd()*0.03,a:0.12+rnd()*0.2}));
for(let i=0;i<n;i++){const t=i/sr;const w=rnd()*2-1;const c=0.10+0.25*Math.exp(-t*14);lp+=(w-lp)*c;lp2+=(lp-lp2)*c;hp+=(lp2-hp)*0.02;let v=(lp2-hp)*2.2*Math.min(t/0.006,1)*(Math.exp(-t*17)+0.25*Math.exp(-t*8));
for(const b of bub){const u=t-b.t;if(u>0)v+=b.a*0.5*Math.exp(-u/b.d)*Math.sin(2*Math.PI*(b.f*u+b.f*3*u*u));}o[i]=v*Math.min((n-i)/800,1);}
let m=0;for(const v of o)m=Math.max(m,Math.abs(v));const b=Buffer.alloc(44+n*2);b.write('RIFF',0);b.writeUInt32LE(36+n*2,4);b.write('WAVEfmt ',8);b.writeUInt32LE(16,16);b.writeUInt16LE(1,20);b.writeUInt16LE(1,22);b.writeUInt32LE(sr,24);b.writeUInt32LE(sr*2,28);b.writeUInt16LE(2,32);b.writeUInt16LE(16,34);b.write('data',36);b.writeUInt32LE(n*2,40);for(let i=0;i<n;i++)b.writeInt16LE(Math.round(o[i]/m*0.8*32767),44+i*2);fs.writeFileSync(name,b);}
[11,4242,90909].forEach((s,i)=>wav('assets/audio/sfx/footstep_water_'+(i+1)+'.wav',s));
