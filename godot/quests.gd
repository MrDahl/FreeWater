extends RefCounted
# The people on the water. Three boats in each water, two favours each.
# Every favour gives one of the six pieces of the map to the next water.
# Kinds of favours:  fish (id, n)   fish (id, kg)   scrap (id, n)   wood (n)   scan (n, needs the sonar)
const Fish=preload("res://fish.gd")
const Scrap=preload("res://scrap.gd")
const PIECES=6
const ALL=63
const MAPS=["Map of Alder Brook","Map of Mountain Lake","Map of Mist Marsh","Chart of the Open Sea","The old chart of the deep"]
# How people in the village of Freewater speak of him, by chapter.
const RANKS=["The man with the suitcase","New in Freewater","That fellow with the rod","A fisherman","One of ours","Captain","The Legend of Freewater"]

# face: skin, hair, coat, and extras for people_art.gd. boat: hull, colour, cargo for people_boats.gd.
const PEOPLE=[
[
	{"name":"Greta","who":"Retired postwoman","face":["e7b48c","d8d6cf","3f6e72","bun glasses"],"boat":["row","3f6e72","parcels"],"quests":[
		{"kind":"fish","id":1,"n":3,"coins":150,"ask":"New, are you? I delivered letters in Freewater for thirty-eight years, so I notice. Bring up 3 perch while I sort these, and you can have a corner of an old map.","thanks":"Striped and lovely. Here. My husband tore the map in six so nobody could blame him for getting lost."},
		{"kind":"wood","n":4,"coins":200,"ask":"My seat has gone soft. Could you spare 4 wood? I will tell you about the board in the harbour.","thanks":"Every great catch has a name on that board. The last line has been empty since before I was born. They say it is waiting for a legend."}]},
	{"name":"Olaf","who":"Beekeeper","face":["dba37c","8a5a34","c98a2e","beard hat"],"boat":["raft","a9713f","hives"],"quests":[
		{"kind":"fish","id":3,"n":2,"coins":180,"ask":"The bees like the quiet out here. So do I. You wouldn't have 2 bream? My sister is coming, and she does not eat honey.","thanks":"She will be here a week. This is kinder than you know. Take this scrap of map, the bees have finished with it."},
		{"kind":"fish","id":6,"kg":4.0,"coins":260,"ask":"There is a pike by the reeds that steals my hats. It must be over 4 kg by now. Would you have a word with it?","thanks":"That is him! And that is my hat. Keep the map, I know the way to the brook by smell."}]},
	{"name":"Mia","who":"Explorer, almost eleven","face":["f0c3a0","b4552e","d9a34a","braids"],"boat":["raft","c7583a","duck"],"quests":[
		{"kind":"fish","id":0,"n":4,"coins":120,"ask":"This is an expedition. The duck is the captain. We need 4 roach for science, and no, you can't ask which science.","thanks":"The captain is pleased. He says you may have one piece of our secret map."},
		{"kind":"fish","id":4,"kg":1.5,"coins":220,"ask":"Did you know tench have red eyes? I need to see one over 1.5 kg, up close. For the logbook.","thanks":"RED! I knew it! When you are a legend, will you tell them you met me first?"}]},
],[
	{"name":"Bram","who":"Miller","face":["e7b48c","c9cac4","e6dfc8","cap moustache"],"boat":["punt","8a6a3c","sacks"],"quests":[
		{"kind":"fish","id":4,"n":3,"coins":350,"ask":"The wheel stopped on Tuesday. Chub in the works, I am sure of it. Catch 3, and we will see if she turns.","thanks":"Hear that? Round and round. Take this. It was holding a window shut."},
		{"kind":"scrap","id":3,"n":2,"coins":450,"ask":"Not only chub. There are nets on the bottom too. If you drag up 2, the whole brook will thank you.","thanks":"Look at the water run. You have done more here in a week than the council did in ten years."}]},
	{"name":"Ines","who":"Painter","face":["b97f56","2e2622","b4552e","beret"],"boat":["punt","6f83a3","easel"],"quests":[
		{"kind":"fish","id":3,"n":3,"coins":380,"ask":"I have been painting grayling for a month, and they will not sit still. Catch 3, slowly, so I can see the fins.","thanks":"That purple! I have been using the wrong purple my entire life. Here, I painted on the back of a map once."},
		{"kind":"fish","id":2,"kg":1.6,"coins":480,"ask":"Now the big one. A brown trout over 1.6 kg, with proper red spots. It is for the town hall in Freewater.","thanks":"It will hang next to the board with the names. The empty line always bothered me. As a composition."}]},
	{"name":"Tobias","who":"Runs the floating tea boat","face":["8d5a3c","211c19","6f9a52","beard"],"boat":["row","6f9a52","teapot"],"quests":[
		{"kind":"scrap","id":1,"n":3,"coins":320,"ask":"Tea? One moment, I am out of cups. 3 old tin cans would do nicely. Rustic is popular.","thanks":"Perfect. People pay extra if it looks dangerous. This piece of map came with the teapot."},
		{"kind":"fish","id":5,"n":2,"coins":460,"ask":"A gentleman wants smoked eel with his tea. I don't judge, I only pour. Could you get me 2?","thanks":"He cried a little. In a good way, I think. Here is the last of my map."}]},
],[
	{"name":"Sigrid","who":"Keeps the ice open","face":["f0c3a0","e6dba8","b8452f","hood"],"boat":["steel","b8452f","shovel"],"quests":[
		{"kind":"fish","id":5,"n":3,"coins":800,"ask":"Eleven winters I have broken this ice, and nobody has ever brought me lunch. 3 arctic char would change that.","thanks":"Hot fish and no talking. You understand mountains. Take this."},
		{"kind":"fish","id":6,"kg":5.0,"coins":1100,"ask":"Under the wall in the north there are lake trout older than my boots. Show me one over 5 kg.","thanks":"Look at that. He was here before the road. Let us call this one even."}]},
	{"name":"Professor Halm","who":"Measures the lake","face":["e7b48c","e6e4dc","4b575e","glasses moustache"],"boat":["steel","4b575e","instruments"],"quests":[
		{"kind":"scrap","id":6,"n":2,"coins":900,"ask":"My instruments are finished, I am afraid. If you find 2 circuit boards on the bottom, I could begin again. You don't happen to know about computers?","thanks":"You soldered this yourself? Hm. You said you were a fisherman. A piece of map, as promised."},
		{"kind":"scan","n":3,"coins":1300,"ask":"Nobody knows how deep this lake is. If you build a sonar, take it to the 3 marks I have put out. And listen.","thanks":"This cannot be right. The third one has no bottom. And what is this, the size of a church? No, no. That is much farther out. Forget I said it."}]},
	{"name":"Nils","who":"Goatherd","face":["dba37c","6b4327","7d8d5c","hat beard"],"boat":["raft","7d6349","goat"],"quests":[
		{"kind":"fish","id":2,"n":4,"coins":750,"ask":"The goat fell in love with the boat, so now we live here. She likes the colours of brook trout. Bring 4, would you?","thanks":"She is smiling. That is her smiling. She was about to eat this map anyway."},
		{"kind":"wood","n":8,"coins":1000,"ask":"She has eaten the railing. And the bench. 8 wood, and please be quick.","thanks":"Good, thick planks. That will last until Friday. The rest of the map, before she sees it."}]},
],[
	{"name":"Maren","who":"Lights the lanterns","face":["d9a184","d8d6cf","5b4a6b","shawl"],"boat":["punt","4a3a2c","lanterns"],"quests":[
		{"kind":"scrap","id":2,"n":4,"coins":1500,"ask":"Every evening I light the marsh, so that nobody is lost. The glass is broken. 4 bottles would keep the dark out.","thanks":"There. You can see the way home from anywhere now. This piece is from my brother. He went out to sea."},
		{"kind":"scan","n":3,"coins":2000,"ask":"There are 3 places where the lights go out by themselves. Take your machine there and tell me what is underneath.","thanks":"Warm water, coming in from the sea. As if something out there is breathing. Yes. That is what my brother said, too."}]},
	{"name":"Pip","who":"Studies frogs","face":["8d5a3c","2e2622","66803f","glasses curls"],"boat":["row","66803f","frogs"],"quests":[
		{"kind":"fish","id":4,"n":4,"coins":1400,"ask":"The asp are eating my frogs! I have names for them all. 4 fewer asp, please. For Gerald.","thanks":"Gerald is safe. He croaked your name. Well, he croaked. Here is a map he was sitting on."},
		{"kind":"fish","id":5,"kg":7.0,"coins":1900,"ask":"Something large has been humming under my boat. I think it is a carp over 7 kg. Could you check?","thanks":"Not even humming. It was my stomach. But what a carp! Take the last piece."}]},
	{"name":"Captain Brandt","who":"Came back from the sea","face":["c98f6d","9b9b95","233345","captain beard"],"boat":["trawler","33424c","nets"],"quests":[
		{"kind":"scrap","id":4,"n":3,"coins":1700,"ask":"You want to go out there? In that? Bring me 3 tyres first. Then I will know that you listen when old men talk.","thanks":"Good. Hang more of them on your own boat. I had none. Come back when you have caught something that frightened you."},
		{"kind":"fish","id":7,"kg":12.0,"coins":2500,"ask":"A sturgeon over 12 kg. If your hands are steady after that one, I will tell you what is in the deep.","thanks":"Steady as a pier. Then sit down. This is not a story I tell twice."}]},
],[
	{"name":"Solveig","who":"Lobster boat","face":["f0c3a0","c98b52","c7583a","cap"],"boat":["trawler","c7583a","pots"],"quests":[
		{"kind":"fish","id":0,"n":5,"coins":2500,"ask":"So you are him. They have a bet about you in Freewater. I need 5 mackerel for bait, and I put my money on you.","thanks":"Quick hands. This was in one of my pots. A bit of a chart, older than any I have seen."},
		{"kind":"fish","id":3,"kg":60.0,"coins":3500,"ask":"The blue sharks are restless. They know when something is coming up. Show me one over 60 kg.","thanks":"See the round marks on its side? Suckers. Each one as big as a plate. Take this, and be careful."}]},
	{"name":"Ravi","who":"Cook without a ship","face":["9a6440","1f1a18","f3efe2","chef moustache"],"boat":["row","ef893b","crates"],"quests":[
		{"kind":"fish","id":2,"n":3,"coins":2600,"ask":"I was a cook on a great ship. Then something white swam past, and we all looked, and nobody steered. 3 cod, please, and I will cook for us both.","thanks":"Salt, butter, patience. He was not angry, you know. He looked tired. This was in my apron."},
		{"kind":"scrap","id":9,"n":2,"coins":3200,"ask":"It is so quiet at night. If you find 2 loudspeakers, I could play music for the ones below. Maybe they are only lonely.","thanks":"Listen. Something is humming along. Third verse, very low."}]},
	{"name":"Elin","who":"Keeps the last lighthouse","face":["e7b48c","2f4f73","e8e2d2","hood glasses"],"boat":["steel","e8e2d2","beacon"],"quests":[
		{"kind":"scan","n":3,"coins":3000,"ask":"I write down everything the light sees. Lately it sees too much. Take your sonar to my 3 marks, and I will draw what you hear.","thanks":"One long, one with arms, and one I will not draw. It fits the old chart exactly."},
		{"kind":"fish","id":4,"kg":90.0,"coins":4500,"ask":"The tuna are fleeing inwards. Catch one over 90 kg, so I can see what it is running from.","thanks":"There is fear in it, but no teeth marks. Whatever is down there, it is not hungry. That is the last piece. Good luck, Legend."}]},
]]

static func empty():
	var list=[]
	for i in 15:list.append([0,false,0])
	return list

static func state(data,area,who):
	return data.quests[area*3+who]

static func current(data,area,who):
	var q=state(data,area,who)
	return PEOPLE[area][who].quests[q[0]] if q[0]<2 else null

static func active(data,area,who):
	return state(data,area,who)[1] and state(data,area,who)[0]<2

static func accept(data,area,who):
	if current(data,area,who)!=null:data.quests[area*3+who]=[state(data,area,who)[0],true,0]

static func need(quest):
	return 1 if quest.has("kg") else quest.n

static func bits(n):
	var count=0
	while n>0:
		count+=n&1
		n>>=1
	return count

static func have(data,area,who):
	var quest=current(data,area,who)
	if quest==null:return 0
	match quest.kind:
		"scrap":return data.scrap[quest.id]
		"wood":return data.wood
		"scan":return bits(state(data,area,who)[2])
	return state(data,area,who)[2]

static func done(data,area,who):
	return active(data,area,who) and have(data,area,who)>=need(current(data,area,who))

# Short words for lists: "3 perch   1/3".
static func task(quest,area):
	match quest.kind:
		"fish":
			var title=Fish.info(area,quest.id).name
			return "%s over %s kg"%[title,String.num(quest.kg,1).trim_suffix(".0")] if quest.has("kg") else "Catch %d %s"%[quest.n,title.to_lower()]
		"scrap":return "Find %d × %s"%[quest.n,Scrap.ITEMS[quest.id].name.to_lower()]
		"wood":return "Bring %d wood"%quest.n
	return "Scan %d marks with the sonar"%quest.n

static func caught(data,area,id,weight):
	var changed=[]
	for who in 3:
		if not active(data,area,who):continue
		var quest=current(data,area,who)
		if quest.kind!="fish" or quest.id!=id or weight<quest.get("kg",0.):continue
		var q=state(data,area,who)
		if q[2]>=need(quest):continue
		q[2]+=1
		changed.append(who)
	return changed

# Hands over what was asked for. Returns the number of the map piece, or -1.
static func deliver(data,area,who):
	if not done(data,area,who):return -1
	var quest=current(data,area,who)
	if quest.kind=="scrap":data.scrap[quest.id]-=quest.n
	if quest.kind=="wood":data.wood-=quest.n
	data.coins+=quest.coins
	var q=state(data,area,who)
	var piece=who*2+q[0]
	data.quests[area*3+who]=[q[0]+1,false,0]
	return piece

static func owns(data,area,piece):
	return state(data,area,piece/2)[0]>piece%2

static func pieces(data,area):
	var n=0
	for i in PIECES:n+=int(owns(data,area,i))
	return n

static func placed(data,area,piece):
	return data.puzzle[area]&(1<<piece)!=0

static func place(data,area,piece):
	if owns(data,area,piece):data.puzzle[area]|=1<<piece

static func complete(data,area):
	return data.puzzle[area]==ALL

# Someone waiting to be paid back is worth fishing for.
static func fish_wanted(data,area):
	var list=[]
	for who in 3:
		if active(data,area,who) and current(data,area,who).kind=="fish" and not done(data,area,who):list.append(current(data,area,who).id)
	return list

static func scrap_wanted(data):
	var list=[]
	for area in 5:
		for who in 3:
			if active(data,area,who) and current(data,area,who).kind=="scrap" and not done(data,area,who):list.append(current(data,area,who).id)
	return list

# Who has put out marks here, or -1.
static func scanner(data,area):
	for who in 3:
		if active(data,area,who) and current(data,area,who).kind=="scan" and not done(data,area,who):return who
	return -1

static func scanned(data,area,mark):
	var who=scanner(data,area)
	return who<0 or state(data,area,who)[2]&(1<<mark)!=0

static func scan(data,area,mark):
	var who=scanner(data,area)
	if who>=0:state(data,area,who)[2]|=1<<mark
