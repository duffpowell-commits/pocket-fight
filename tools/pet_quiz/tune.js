const fs=require('fs'),load=require('./load.js');let sd=+process.argv[2]||3;const R=()=>(sd=(sd*48271)%2147483647)/2147483647,G=()=>Math.sqrt(-2*Math.log(R()+1e-9))*Math.cos(6.283*R());
const zero={sd:Array(8).fill(1),bias:{},nudge:{}};let E=load({...zero,bias:new Proxy({},{get:()=>0}) });
// sd of each trait over random answers to a typical 10
{const qs=[...E.FIXED,...E.BANK.slice(0,2),E.GATE];const v=Array(8).fill(0);const all=[...E.FIXED,...E.BANK,E.GATE];const w=q=>E.BANK.includes(q)?2/E.BANK.length:1;all.forEach(q=>q.a.forEach(o=>o.c.forEach((x,i)=>v[i]+=x*x/4*w(q))));zero.sd=v.map(x=>+Math.sqrt(x).toFixed(3))}
console.log('sd',zero.sd.join(' '));
const IDS=E.IDS,nudge={},bias={};IDS.forEach(k=>{nudge[k]=Array(8).fill(0);bias[k]=0});
function world(){return load({sd:zero.sd,bias,nudge})}
// fast sim
function sim(E,n,mode){const P=IDS.map(k=>E.POINT[k]),b=IDS.map(k=>bias[k]),C=E.QS.map(q=>q.a.map(o=>o.c)),lead=new Array(IDS.length).fill(0),nF=E.FIXED.length;
 const D=C.map(q=>q.map(c=>P.map(p=>E.dot(c,p))));
 for(let i=0;i<n;i++){const taste=mode(i);const s=new Float64Array(IDS.length);const used=[];const step=(qi)=>{const w=C[qi].map(c=>taste?Math.exp(1.1*E.dot(c,taste)):1);let r=R()*w.reduce((x,y)=>x+y),a=0;while((r-=w[a])>0&&a<3)a++;for(let k=0;k<IDS.length;k++)s[k]+=D[qi][a][k];used.push(qi)};
  for(let q=0;q<nF;q++)step(q);
  for(let t=0;t<2;t++){const f=Math.sqrt((nF+t)/10),o=[...s.keys()].sort((x,y)=>s[y]+b[y]*f-s[x]-b[x]*f).slice(0,6);let bq=-1,bv=-1;for(let q=nF;q<nF+E.BANK.length;q++){if(used.includes(q))continue;let v=0;for(let a=0;a<4;a++){const d=o.map(k=>D[q][a][k]),m=d.reduce((x,y)=>x+y)/6;v+=d.reduce((x,y)=>x+(y-m)**2,0)}if(v>bv){bv=v;bq=q}}step(bq)}
  step(C.length-1);let m=0;for(let k=1;k<IDS.length;k++)if(s[k]+b[k]>s[m]+b[m])m=k;lead[m]++}
 return lead}
const mix=i=>i%2?Array.from({length:8},()=>G()):null;
function calib(it,n){for(let t=0;t<it;t++){E=world();const l=sim(E,n,mix),lr=.35/(1+t*.12);IDS.forEach((k,i)=>bias[k]-=lr*Math.log((l[i]+n/IDS.length*.05)/(n/IDS.length)));const m=IDS.reduce((s,k)=>s+bias[k],0)/IDS.length;IDS.forEach(k=>bias[k]=bias[k]-m)}}
// play as one animal: greedy
function self(E){const bad=[];let marg=0;IDS.forEach(k=>{const log=[];while(log.length<E.TOTAL){const q=E.nextQ(log);const d=E.QS[q].a.map(o=>E.dot(o.c,E.POINT[k]));log.push([q,d.indexOf(Math.max(...d))])}const s=E.scores(log);const r=[...IDS].sort((a,b)=>s[b]-s[a]);if(r[0]!==k)bad.push([k,r[0],+(s[r[0]]-s[k]).toFixed(2)])});return bad}
calib(14,6000);E=world();let bad=self(E);console.log('start: self fails',bad.length,JSON.stringify(bad));
const t0=Date.now();let round=0;
while(Date.now()-t0<20000&&round<60){round++;E=world();bad=self(E);
 // push losers away from who beat them, and crowded pairs apart
 bad.forEach(([k,w])=>{for(let i=0;i<8;i++){const d=E.POINT[k][i]-E.POINT[w][i];nudge[k][i]+=d*.5;nudge[w][i]-=d*.12}});
 for(let i=0;i<IDS.length;i++)for(let j=i+1;j<IDS.length;j++){const c=E.dot(E.POINT[IDS[i]],E.POINT[IDS[j]]);if(c>.86)for(let x=0;x<8;x++){const d=E.POINT[IDS[i]][x]-E.POINT[IDS[j]][x];nudge[IDS[i]][x]+=d*.12;nudge[IDS[j]][x]-=d*.12}}
 // too heavy a handicap means the animal sits at an edge or in a hole: pull it toward or away from the middle of the crowd is not needed, just cap the nudge
 IDS.forEach(k=>nudge[k]=nudge[k].map(x=>Math.max(-.9,Math.min(.9,x))));calib(4,5000)}
calib(12,20000);E=world();bad=self(E);const l=sim(E,60000,mix).map(x=>100*x/60000);
console.log('rounds',round,'self fails',bad.length,JSON.stringify(bad));console.log('lead % min',Math.min(...l).toFixed(2),'max',Math.max(...l).toFixed(2));console.log('bias',IDS.map(k=>k+' '+bias[k].toFixed(2)).join(', '));
console.log('biggest nudge',Math.max(...IDS.flatMap(k=>nudge[k].map(Math.abs))).toFixed(2),'mean',(IDS.flatMap(k=>nudge[k].map(Math.abs)).reduce((a,b)=>a+b)/(8*IDS.length)).toFixed(2));
const rd=x=>+x.toFixed(3);fs.writeFileSync('tuned'+(process.argv[2]||'')+'.json',JSON.stringify({sd:zero.sd,bias:Object.fromEntries(IDS.map(k=>[k,rd(bias[k])])),nudge:Object.fromEntries(IDS.map(k=>[k,nudge[k].map(rd)])),fails:bad.length,worst:Math.max(...l)-Math.min(...l)}));
