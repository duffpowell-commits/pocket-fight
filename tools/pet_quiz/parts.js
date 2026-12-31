/* Every part is its own pick. Who can give what; parts in NONE can also be left off. */
const FEET={fox:'paws',cat:'paws',wolf:'paws',bear:'paws',rabbit:'paws',raccoon:'paws',croc:'claws',frog:'toes',zebra:'hooves',deer:'hooves',goat:'hooves',boar:'hooves',giraffe:'hooves',bison:'hooves',rhino:'feet',elephant:'feet',owl:'talons',eagle:'talons',cassowary:'talons'};
const ALLK=Object.keys(ANIMALS), byGroup=f=>ALLK.filter(f);
const GIVES={body:ALLK,face:ALLK,eyes:ALLK,ears:byGroup(k=>ANIMALS[k].loud.ears>0||k==='hyena'),tail:ALLK,coat:ALLK,feet:Object.keys(FEET)};
for(const p of ['wings','horns','back','arms']) GIVES[p]=byGroup(k=>ANIMALS[k].sig.includes(p));
const NONE=['ears','wings','horns','back','arms','feet'];
/* What an animal is known for comes with it: wings, horns, a back or arms, best-placed animal first. Eyes, ears and tail go to
   whoever is best known for them, and an animal with nothing yet goes first. The lead gives the coat and the feet. */
function parts(names,lead,face){
  const got={}, loud=(k,p)=>ANIMALS[k].loud[p];
  for(const p of ['wings','horns','back','arms']) got[p]=names.find(k=>ANIMALS[k].sig[0]===p)||names.find(k=>GIVES[p].includes(k))||null;
  got.coat=lead; got.feet=FEET[lead]?lead:null;
  const has=k=>[lead,face,got.wings,got.horns,got.back,got.arms].includes(k);
  names.filter(k=>!has(k)).forEach(k=>{ const p=['eyes','ears','tail'].filter(p=>!got[p]&&GIVES[p].includes(k)).sort((a,b)=>loud(k,b)-loud(k,a))[0]; if(p) got[p]=k; });
  ['eyes','ears','tail'].forEach(p=>{ if(got[p]) return; const best=k=>loud(k,p)+(p!=='tail'&&k===face?.9:0)+(p==='tail'&&k===lead?.9:0);
    got[p]=[...names].filter(k=>GIVES[p].includes(k)).sort((a,b)=>best(b)-best(a))[0]||null; });
  // nobody is left out: an animal with nothing takes a part from one that has another to spare
  const jobs=k=>[lead,face,...['eyes','ears','tail','wings','horns','back','arms'].map(p=>got[p])].filter(x=>x===k).length;
  names.forEach(k=>{ if(jobs(k)) return; const p=[...ANIMALS[k].sig,'tail','eyes','ears'].find(p=>GIVES[p].includes(k)&&(!got[p]||jobs(got[p])>1)); if(p) got[p]=k; else got.coat=k; });
  if(got.ears&&jobs(got.ears)>1&&!GIVES.ears.includes(face)&&loud(got.ears,'ears')<2) got.ears=null; // a beak or a shell doesn't need small round ears
  return got;
}
