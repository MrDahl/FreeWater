extends RefCounted
# Every scene in the game, in order. A page is [picture, words].
# Pictures are built in sets.gd.
const SCENES={
	"prologue":{"title":"Prologue   •   Log off","pages":[
		["city","For forty-one years he wrote code. The last bug took eleven days to find. It was a missing comma."],
		["screen","That night he saw himself in the dark screen, and did not know the old man looking back."],
		["boxes","So he sold everything. The flat, the car, the three monitors. The office chair he gave away. Nobody wanted that chair."],
		["road","The advert was short. \"Small hut by a lake, near Freewater. Needs love. No signal.\" He read the last two words twice, and packed a bag."],
		["hut","The hut leaned a little to the left. So did he, these days. It felt like a good match."],
		["pier","There was a rod behind the door and a loaf of bread on the table. How hard could it be?"]]},
	"finn":{"title":"Chapter 1   •   Forest Lake","pages":[
		["visit","\"Three fish,\" said a voice. \"My first summer here, I caught my own hat. Twice.\" His name was Finn, and he had been fishing since before there were zip codes."],
		["first_boat","\"That is my old boat. She floats, mostly. Borrow her until you are done with the lake.\" He thought about it. \"Nobody is ever done with the lake.\""],
		["hut","\"Eight kinds of fish live in here. Learn them all, patch the hull, and I will show you where the brook goes. No hurry.\" It was the nicest deadline he had ever been given."]]},
	"ch2":{"title":"Chapter 2   •   Alder Brook","pages":[
		["visit","\"All eight? Even the catfish?\" Finn took off his cap, which he only did for funerals and large fish."],
		["brook","The brook ran fast and golden under the alders. For the first time in years, something was moving quickly and it was not his problem."],
		["brook","He noticed he had stopped checking his pocket for a phone. He did not notice when."]]},
	"rake":{"title":"Chapter 2   •   The other rod","pages":[
		["rake","Finn held out a second rod. It was short and heavy, with a hook like a bent question. \"No good for fish,\" he said. \"This one goes all the way down.\""],
		["brook","\"People have dropped things in this water for a hundred years. The town had a man who took them up again, until he got old.\" He looked at his own hands."],
		["rake","\"One rod for the fish, and one for the water. Change when you like. It will not all be treasure, but every boot you take is a boot the trout need not look at.\""]]},
	"scrap":{"title":"Chapter 2   •   One man's trash","pages":[
		["bench","It was not a fish. It was the sort of thing people drop in the water when they think nobody is looking."],
		["visit","\"Bring it home,\" said Finn. \"Build a workshop and hang tyres on that boat, before a big one folds her like a letter. Most things can become something else. Look at you.\""]]},
	"clean1":{"title":"Ten things lighter","pages":[
		["girl","A girl stood on the bank with her shoes in her hand. \"Mum says we can swim here again,\" she said. \"Who did that?\" He looked behind him. There was nobody else."],
		["letter","The town council sent 400 coins and a thank-you note with three spelling mistakes. Finn read it twice, very slowly, and put it in his hat."]]},
	"clean2":{"title":"Thirty things lighter","pages":[
		["quay","In Freewater the baker had put a bin on the quay. The school had painted a sign: THE FISH LIVE HERE. BOOTS DO NOT."],
		["letter","Another envelope, 1,200 coins this time. \"They want your name for the newspaper,\" said Finn. \"I told them you were busy.\""]]},
	"clean3":{"title":"Sixty things lighter","pages":[
		["seat","On the quay stood a new bench of old planks. The brass plate said: FOR THE MAN WHO TOOK IT ALL UP AGAIN. It was a very good bench."],
		["fire","\"Forty-one years of code,\" he said by the fire, \"and this is the first thing I fixed that stayed fixed.\" There were 3,000 coins in the envelope. It was the note he kept."]]},
	"sonar":{"title":"The machine","pages":[
		["bench","He had sworn never to touch a computer again. This one had a snail in it, ran on a car battery, and could only do one thing."],
		["bench","It went ping. Far below, something large went quiet and listened. He was surprised to find that he was smiling."]]},
	"ch3":{"title":"Chapter 3   •   Mountain Lake","pages":[
		["fire","\"There is a lake up where the snow stays,\" said Finn by the fire. \"The fish are old there. Older than me, some of them. Politer, too.\""],
		["mountain","The water was so clear that the boat seemed to hang in the air. Far below, something large turned over in its sleep."],
		["mountain","He used to be afraid of silence. Up here it sounded like someone holding a door open."]]},
	"ch4":{"title":"Chapter 4   •   Mist Marsh","pages":[
		["marsh","\"Take the lantern,\" said Finn. \"The marsh is kind, but it likes to rearrange things.\""],
		["marsh","He understood the marsh at once. No map, no comments, a hundred years of small changes, and somehow it all worked."],
		["fire","That night Finn looked toward the coast for a long time. \"I went out there once,\" he said. \"I came back. That is the short version.\""]]},
	"legends":{"title":"What the captain saw","pages":[
		["tales","\"There are three,\" said Captain Brandt. \"The white one took my ship. The red one took my anchor. The third one only looked at me, and I went home and sold my nets.\""],
		["harbour","\"In the harbour in Freewater hangs a board with the name of every great fisherman. The last line is empty. It has always been empty.\""],
		["harbour","\"Meet all three and come back, and you are not a fisherman any longer. You are the Legend of Freewater.\" He looked at the old man in the yellow coat. \"Strange. I believe you might.\""]]},
	"ch5":{"title":"Chapter 5   •   The Open Sea","pages":[
		["visit","The hut stood straight. The boat was new from keel to mast. Finn walked around it all and found nothing to complain about, which clearly bothered him."],
		["sea","\"There are three of them,\" he said at last. \"A white one, a red one, and one we do not talk about. Fish the sea first. They come when you know it.\""],
		["sea","Behind him was everything he had learned. In front of him there was no other side."]]},
	"whale":{"title":"The white one","pages":[
		["whale","The whale came up beside the boat and looked at him with one small, tired eye. It was full of other people's harpoons."],
		["whale","He put down the rod, leaned out, and pulled them free, one by one. It took all afternoon. It was the best debugging he had ever done."]]},
	"kraken":{"title":"The red one","pages":[
		["kraken","It took the line, the anchor and his hat. Then it held the hat up to the light, turned it around, and gave it back."],
		["visit","\"So that is where mine went,\" said Finn, when he heard. \"Both times.\""]]},
	"ending":{"title":"Epilogue   •   Offline","pages":[
		["deep","The sea went flat. Then it stood up. It was older than the hills, and it had very heavy eyes."],
		["deep","\"PLEASE,\" it said, in a voice like a harbour. \"FOR TEN THOUSAND YEARS THEY CALL AND CALL. I ONLY WANT SOME QUIET.\""],
		["deep","He knew that feeling exactly. So he told it about the little hut, and the lake, and the trick with the phone."],
		["end","Now there are three of them by the fire most evenings. One of them has to sit in the water."],
		["board","On the board in Freewater harbour there is a name on the last line now. He asked if they could use a smaller font."],
		["end","Nobody says much. The fish are biting.\n\nThe End. The water is still there whenever you are."]]},
	"bet":{"title":"The bet","pages":[
		["fire","\"A roach can reach nine hundred grams,\" said Finn one evening. \"Mine was eight hundred and ninety. Nobody believed me.\""],
		["end","So they made a bet, the three of them. One really big fish of every kind. The fish book keeps the score, and there is no last day."]]},
	"won":{"title":"The last star","pages":[
		["fire","The last star was in the book. Finn turned the pages for a long time. \"Well,\" he said. \"Then the coffee is on me.\""],
		["end","\"FOREVER?\" asked the one in the water.\n\nForever turned out to be fine."]]},
}

static func pages(id):
	return SCENES[id].pages
