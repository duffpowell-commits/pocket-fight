/* Answers in, pet out. Each answer moves the player along eight traits. Each animal is a point in the same eight traits.
   The closest animals win, with a small handicap per animal (TUNED.bias) so none of them comes up too often. */
const IDS=Object.keys(ANIMALS), PARTS=['eyes','ears','tail'], MAX=5, TOTAL=FIXED.length+3, THIRD=.22;
const vec=o=>AXES.map(a=>o[a]||0), dot=(a,b)=>{let s=0;for(let i=0;i<a.length;i++)s+=a[i]*b[i];return s};
[...FIXED,...BANK,GATE].forEach(q=>{ const vs=q.a.map(o=>vec(o.v)), m=AXES.map((_,i)=>vs.reduce((s,v)=>s+v[i],0)/vs.length); q.a.forEach((o,j)=>{ o.c=vs[j].map((x,i)=>(x-m[i])/TUNED.sd[i]); }); });
const POINT={}; { const mean=AXES.map((_,i)=>IDS.reduce((s,k)=>s+ANIMALS[k].v[i],0)/IDS.length); IDS.forEach(k=>{ const v=ANIMALS[k].v.map((x,i)=>x-mean[i]+(TUNED.nudge[k]?.[i]||0)), l=Math.hypot(...v); POINT[k]=v.map(x=>x/l); }); }
/* log: [{q, a}] where q is a question object and a the answer's index */
const QS=[...FIXED,...BANK,GATE], qOf=i=>QS[i], GATE_I=QS.length-1;
function scores(log){ const u=AXES.map(()=>0); log.forEach(([q,a])=>qOf(q).a[a].c.forEach((x,i)=>u[i]+=x)); const s={}; IDS.forEach(k=>s[k]=dot(u,POINT[k])+TUNED.bias[k]*Math.sqrt(log.length/TOTAL)); return s; }
/* The next question: seven fixed, two that best tell the closest six animals apart, then the gate. */
function nextQ(log){
  const n=log.length; if(n<FIXED.length) return n; if(n>=TOTAL-1) return GATE_I;
  const s=scores(log), top=[...IDS].sort((a,b)=>s[b]-s[a]).slice(0,6), used=new Set(log.map(l=>l[0])); let best=-1,bv=-1;
  BANK.forEach((q,i)=>{ const qi=FIXED.length+i; if(used.has(qi)) return; let v=0; q.a.forEach(o=>{ const d=top.map(k=>dot(o.c,POINT[k])), m=d.reduce((x,y)=>x+y)/6; v+=d.reduce((x,y)=>x+(y-m)**2,0); }); if(v>bv){bv=v;best=qi;} });
  return best;
}
/* Lead = the closest animal. The other two cover the sides of you that the lead misses: take the lead's share out of the answers,
   find who is closest to what's left, and do it once more. No two from the same group, so a pet is never three furry things. */
const SHARE=.55;
function petFrom(log){
  const s=scores(log), bias=k=>TUNED.bias[k], raw={}; IDS.forEach(k=>raw[k]=s[k]-bias(k)*Math.sqrt(log.length/TOTAL));
  const lead=IDS.reduce((a,b)=>s[b]>s[a]?b:a), names=[lead], left={...raw}; let last=lead;
  while(names.length<3){ const take=SHARE*left[last]; IDS.forEach(k=>left[k]-=take*dot(POINT[last],POINT[k]));
    const next=IDS.filter(k=>!names.some(n=>ANIMALS[n].g===ANIMALS[k].g)).reduce((a,b)=>left[b]+TUNED.side[b]>left[a]+TUNED.side[a]?b:a);
    if(names.length===2&&left[next]<raw[lead]*THIRD) break; names.push(next); last=next; }
  const seen=log.filter(l=>qOf(l[0]).seen), fs=k=>seen.reduce((t,[q,a])=>t+dot(qOf(q).a[a].c,POINT[k]),0), face=[...names].sort((a,b)=>fs(b)-fs(a))[0];
  return {names,lead,face,...parts(names,lead,face),colour:'born',score:s};
}
/* One reason each: the answer that pulled hardest toward that animal, never the same answer twice in one pet. */
function reasons(log,names){
  const pull=names.map(k=>log.map(([q,a],i)=>({i,o:qOf(q).a[a],d:dot(qOf(q).a[a].c,POINT[k])})).sort((x,y)=>y.d-x.d).slice(0,6)); let best=null,bv=-1e9;
  (function go(i,used,pick,v){ if(i===names.length){ if(v>bv){bv=v;best=pick;} return; } pull[i].forEach(x=>{ if(!used.includes(x.i)) go(i+1,[...used,x.i],[...pick,x],v+x.d); }); })(0,[],[],0);
  return Object.fromEntries(names.map((k,i)=>[k,best[i].o.b]));
}
/* The narrator's three notes: the traits this player leaned on hardest. */
function notesOn(log){ const u=AXES.map(()=>0); log.forEach(([q,a])=>qOf(q).a[a].c.forEach((x,i)=>u[i]+=x)); return AXES.map((a,i)=>[a,u[i]]).sort((x,y)=>Math.abs(y[1])-Math.abs(x[1])).slice(0,3).map(([a,x])=>NOTES[a][x>0?0:1]); }
