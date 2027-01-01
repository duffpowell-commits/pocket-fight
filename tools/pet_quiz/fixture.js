// 400 interviews played by the page's own engine, for test_quiz_matches_the_page: node fixture.js > ../../tests/fixtures/pet_quiz_page.json
const E=require('./load.js')();let sd=77;const R=()=>(sd=(sd*48271)%2147483647)/2147483647;const out=[];
for(let i=0;i<400;i++){const log=[];while(log.length<E.TOTAL)log.push([E.nextQ(log),Math.floor(R()*4)]);const p=E.petFrom(log);delete p.score;delete p.colour;out.push({log,pet:p,why:E.reasons(log,p.names),notes:E.notesOn(log)})}
console.log(JSON.stringify(out));
