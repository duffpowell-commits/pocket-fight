/* Seven fixed questions, two picked from BANK to split the closest matches, then the gate. t = what an answer says about you, on AXES. */
const Q_=(lead,q,a,seen)=>({lead,q,seen,a:a.map(([t,b,v])=>({t,b,v}))});
//             bold patient crew sly kind loud stubborn notice
const FIXED=[
 Q_('We’ll start with an easy one.','Your friend shows you their new tattoo. It’s spelled wrong.',[
  ['Tell them. Better me than a stranger.','you told them about the tattoo',{bold:2,sly:-2,crew:1}],
  ['“I love it.” Then find someone who can fix it.','you said you loved the tattoo, then went looking for someone to fix it',{kind:2,sly:1.5,crew:.5}],
  ['Say nothing. See how long it takes.','you said nothing about the tattoo and waited',{patient:2,notice:1,kind:-1.5,bold:-1}],
  ['“Wait, is that the joke?”','you gave them a way out of the tattoo',{loud:1,patient:-2,stubborn:-1.5,notice:.5}]]),
 Q_('Everything has a night version.','It’s 2 a.m. Something falls over in your kitchen.',[
  ['I was already awake. I heard it before it fell.','you heard it before it fell',{notice:2.5,bold:-1}],
  ['Go look. Leave the light off.','you went to look and left the light off',{sly:1.5,bold:1.5,loud:-2,crew:-.5}],
  ['Stomp in loud, so it knows I’m coming.','you stomped into the kitchen on purpose',{loud:2.5,bold:1.5,sly:-1.5}],
  ['It’ll still be on the floor in the morning.','you went back to sleep',{notice:-2.5,patient:1.5,stubborn:1}]]),
 Q_('I’ve watched two hippos have this exact problem.','You’re winning a board game and your friend is getting mad about it.',[
  ['Finish it fast. That’s the kind thing to do.','you called winning fast a kindness',{bold:1.5,kind:-2,patient:-1.5}],
  ['Start losing, and make it look real.','you threw the game and nobody noticed',{sly:2,kind:2,stubborn:-1.5}],
  ['Same speed. It’s a board game.','you didn’t change your pace for anybody',{stubborn:2.5,patient:1,crew:-1}],
  ['“Who wants food?”','you fixed the mood with food',{crew:2,kind:1.5,loud:1,stubborn:-.5}]]),
 Q_('Look at the lens for this one, not at me.','What do people get wrong when they first meet you?',[
  ['They think I’m mad. That’s my face.','people think you’re mad and it’s only your face',{stubborn:1,loud:-1,crew:-1.5,patient:1}],
  ['They think they can push me. That lasts a day.','people think they can push you, for about a day',{kind:1.5,stubborn:2,loud:-1}],
  ['They think I’m kidding.','people think you’re kidding',{loud:2,sly:1.5,crew:1,patient:-1}],
  ['They think I didn’t notice.','people think you didn’t notice',{notice:2.5,loud:-1,sly:.5}]],1),
 Q_('This one isn’t about me.','Someone takes the credit for your work, in front of everyone.',[
  ['Ask them one question about it. Only one.','you needed only one question',{sly:2,notice:1.5,bold:.5}],
  ['“That was mine.” Right there.','you said “that was mine” out loud',{bold:2.5,loud:1.5,sly:-2}],
  ['Let them. It’ll break, and only I can fix it.','you let them have the credit, and the problem that comes with it',{patient:2.5,kind:-1.5,crew:-1.5}],
  ['I don’t have to. My friends are already loud.','your friends got loud before you did',{crew:3,kind:.5,bold:-.5}]]),
 Q_('Picture a watering hole.','You’re at a party and you only know the host.',[
  ['Find the dog. Stay with the dog.','you spent the party with the dog',{kind:2.5,loud:-1.5,bold:-1}],
  ['An hour later I know three secrets.','you left the party with three secrets',{notice:1.5,sly:2,crew:1}],
  ['Sit down at the loudest table.','you sat down at the loudest table',{loud:2.5,crew:1,bold:1,notice:-1}],
  ['Leave without telling anyone. Great party.','you left the party and told nobody',{crew:-2.5,loud:-1.5,stubborn:.5}]],1),
 Q_('We now come to the food.','One slice of pizza left. Everyone is being polite.',[
  ['Not anymore.','you ended the pizza problem',{bold:2,patient:-2,kind:-1}],
  ['Cut it into tiny, fair pieces.','you cut one slice into fair pieces',{kind:1.5,crew:2,sly:-1}],
  ['“Is that a spider?”','you invented a spider for one slice of pizza',{sly:2.5,loud:1.5,patient:-1}],
  ['Wait. They’ll all give up.','you outwaited the whole table for one slice',{patient:2.5,stubborn:1.5}]]),
];
const GATE=Q_('Last one. Take your time.','A gate has been open all night. The animal behind it hasn’t left.',[
  ['Open all the other gates too.','you opened all the other gates too',{bold:1.5,loud:1,crew:1,stubborn:1}],
  ['Shut it again. It’s warm in there.','you shut the gate again, because it was warm in there',{bold:-2.5,kind:1,stubborn:1}],
  ['Walk out first. See if it follows.','you walked out first, to see if it followed',{bold:1,sly:1,stubborn:-2,notice:-.5}],
  ['Leave it open. Sit down. Wait.','you left the gate open, sat down and waited',{patient:2.5,kind:1,loud:-1,stubborn:-.5}]]);
const BANK=[
 Q_('I want to be sure about something.','You’re driving with friends, and you’re lost.',[
  ['Keep going. Every road ends somewhere.','you kept driving, because every road ends somewhere',{stubborn:2.5,bold:1,notice:-1}],
  ['Pull over and ask a stranger.','you pulled over and asked a stranger',{crew:1.5,stubborn:-2.5,bold:.5}],
  ['I’ve known for ten minutes. Nobody asked.','you knew you were lost for ten minutes and didn’t say',{notice:2.5,patient:1.5,kind:-.5}],
  ['Call it the scenic route.','you called being lost the scenic route',{sly:1.5,loud:2,kind:1}]]),
 Q_('Animals settle this one with their teeth.','Someone is parked in your spot.',[
  ['Park right behind them.','you parked them in',{bold:2.5,kind:-2,stubborn:1}],
  ['Leave a note. A very nice note.','you left a very nice note',{sly:2,loud:-1.5,kind:.5}],
  ['Park somewhere else. Remember the car.','you parked somewhere else and remembered the car',{patient:2,notice:1.5,kind:-1.5}],
  ['It’s a spot.','you decided a parking spot is a parking spot',{stubborn:-2,kind:1.5,notice:-1}]]),
 Q_('This happened to us once, in a cave.','The power goes out in the middle of a party.',[
  ['Find the breaker in the dark.','you went to find the breaker in the dark',{bold:2,notice:1,crew:-1}],
  ['Start a ghost story.','you started a ghost story in the dark',{loud:2.5,crew:1.5}],
  ['Stay exactly where I am.','you stayed exactly where you were in the dark',{patient:2,bold:-1.5,stubborn:1.5}],
  ['Count everyone.','you counted everyone in the dark',{crew:2,kind:2,notice:1}]]),
 Q_('Eye contact matters in my work.','A kid on the bus won’t stop staring at you.',[
  ['Stare back until one of us wins.','you stared back at a kid until someone won',{stubborn:2.5,bold:1,kind:-1}],
  ['Do the face.','you did the face',{loud:2,kind:2}],
  ['Look out the window.','you looked out the window',{loud:-2,crew:-1.5,bold:-1}],
  ['Wait till they look away. Then stare.','you waited till the kid looked away, then stared',{sly:2,patient:1.5,notice:.5}]]),
 Q_('You can tell a lot by how something lifts.','A couch has to go up four flights of stairs.',[
  ['Take the heavy end.','you took the heavy end of the couch',{bold:1,kind:1.5,sly:-2,stubborn:1}],
  ['Call five people.','you called five people about a couch',{crew:2.5,loud:1}],
  ['Take the legs off first.','you took the legs off the couch first',{notice:2,sly:1,patient:1}],
  ['The couch lives down here now.','you let the couch live downstairs',{stubborn:1,notice:-2,bold:-1,patient:.5}]]),
 Q_('Nobody asked me either.','Your best friend is about to buy a terrible boat.',[
  ['Say it once. Say it clearly.','you said it once about the boat, clearly',{bold:2,sly:-2,loud:-.5}],
  ['Take them for a ride in it first.','you let the boat make the argument',{sly:2.5,patient:1.5}],
  ['Learn to fix boats.','you learned to fix boats for somebody else’s boat',{kind:2.5,crew:1.5,patient:1}],
  ['Buy half of it.','you bought half of a terrible boat',{crew:1.5,notice:-2,loud:1,patient:-1}]]),
 Q_('Stay calm for this one.','There’s a wasp in the car, and you’re driving.',[
  ['It’s a passenger now.','you gave the wasp a ride',{notice:-1.5,stubborn:1,kind:1.5,patient:1}],
  ['Pull over. Everybody out.','you got everybody out of the car',{crew:2,bold:-1.5,loud:1}],
  ['Window down. Don’t move.','you put the window down and didn’t move',{patient:2,sly:1,loud:-1.5,notice:1}],
  ['One hand on the wheel. One shoe.','you went after a wasp with one shoe',{bold:2.5,patient:-2,kind:-1}]]),
 Q_('I’m told this one is common.','You find a door in your house that you’ve never noticed.',[
  ['Open it.','you opened the door',{bold:2.5,patient:-1.5,notice:-.5}],
  ['Put a chair against it.','you put a chair against the door',{bold:-2,stubborn:2,notice:1}],
  ['Knock.','you knocked on the door first',{kind:2,sly:-.5,crew:1,stubborn:-1}],
  ['Tell nobody.','you told nobody about the door',{sly:1.5,crew:-2.5,loud:-1}]]),
 Q_('Every species has one of these.','Karaoke. They’ve just called your name.',[
  ['I’m already on the table.','you were already on the table',{loud:3,bold:1.5,patient:-.5}],
  ['I signed up my friend. Under my name.','you signed your friend up under your name',{sly:2.5,kind:-1,crew:.5}],
  ['One song. Do it right. Sit down.','you sang one song, did it right and sat down',{stubborn:1.5,patient:1,crew:-1.5,loud:.5}],
  ['Only if everybody comes up.','you brought everybody up with you',{crew:2.5,kind:1,bold:-1}]]),
 Q_('We see this at every river.','People start lining up behind you. You don’t know what for.',[
  ['Stay put. I’m first.','you stayed first in a line for nothing',{stubborn:2,loud:1,bold:1,kind:-1}],
  ['Ask what we’re waiting for.','you asked what the line was for',{sly:-2,crew:1.5,patient:-1.5}],
  ['Step out. Watch it keep going.','you stepped out and watched the line keep going',{sly:1.5,notice:2,crew:-1.5}],
  ['Let someone go ahead of me.','you let someone go ahead of you',{kind:2.5,stubborn:-2,bold:-.5}]]),
];
/* What the narrator writes down. Never a type, never a score. */
const NOTES={bold:['Walks toward the noise.','Knows where the exits are.'],patient:['Can wait longer than I can.','Had answered before I finished asking.'],crew:['Says “we” a lot.','Came alone. Will leave alone.'],
 sly:['Answered a different question than I asked.','Means exactly what comes out.'],kind:['Asked if I’d eaten.','Did not ask if I’d eaten.'],loud:['Didn’t need the microphone.','I had to turn the microphone up.'],
 stubborn:['I tried to change the subject. No.','Changed seats twice. Both were better.'],notice:['Counted the lights in here.','Didn’t see the camera until question four.']};
if(typeof module!=='undefined') module.exports={FIXED,GATE,BANK,NOTES};
