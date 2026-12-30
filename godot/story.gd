extends RefCounted
# Every scene in the game, in order. A page is [picture, words].
# Pictures are drawn in story_art.gd.
const SCENES={
	"prologue":{"title":"Prologue   •   Log off","pages":[
		["city","For forty-one years he wrote code. The last bug took eleven days to find. It was a missing comma."],
		["screen","That night he saw himself in the dark screen, and did not know the old man looking back."],
		["boxes","So he sold everything. The flat, the car, the three monitors. The office chair he gave away. Nobody wanted that chair."],
		["road","The advert was short. \"Small hut by a lake, near Freewater. Needs love. No signal.\" He read the last two words twice, and packed a bag."],
		["hut","The hut leaned a little to the left. So did he, these days. It felt like a good match."],
		["pier","There was a rod behind the door and a loaf of bread on the table. How hard could it be?"]]},
	"finn":{"title":"Chapter 1   •   Forest Lake","pages":[
		["finn","\"Three fish,\" said a voice. \"My first summer here, I caught my own hat. Twice.\" His name was Finn, and he had been fishing since before there were zip codes."],
		["boat","\"That is my old boat. She floats, mostly. Borrow her until you are done with the lake.\" He thought about it. \"Nobody is ever done with the lake.\""],
		["hut","\"Eight kinds of fish live in here. Learn them all, patch the hull, and I will show you where the brook goes. No hurry.\" It was the nicest deadline he had ever been given."]]},
	"ch2":{"title":"Chapter 2   •   Alder Brook","pages":[
		["finn","\"All eight? Even the catfish?\" Finn took off his cap, which he only did for funerals and large fish."],
		["brook","The brook ran fast and golden under the alders. For the first time in years, something was moving quickly and it was not his problem."],
		["brook","He noticed he had stopped checking his pocket for a phone. He did not notice when."]]},
	"scrap":{"title":"Chapter 2   •   One man's trash","pages":[
		["bench","It was not a fish. It was the sort of thing people drop in the water when they think nobody is looking."],
		["finn","\"Bring it home,\" said Finn. \"Build a workshop and hang tyres on that boat, before a big one folds her like a letter. And wind the line in empty now and then. The bottom is full of shops.\""]]},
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
		["finn","The hut stood straight. The boat was new from keel to mast. Finn walked around it all and found nothing to complain about, which clearly bothered him."],
		["sea","\"There are three of them,\" he said at last. \"A white one, a red one, and one we do not talk about. Fish the sea first. They come when you know it.\""],
		["sea","Behind him was everything he had learned. In front of him there was no other side."]]},
	"whale":{"title":"The white one","pages":[
		["whale","The whale came up beside the boat and looked at him with one small, tired eye. It was full of other people's harpoons."],
		["whale","He put down the rod, leaned out, and pulled them free, one by one. It took all afternoon. It was the best debugging he had ever done."]]},
	"kraken":{"title":"The red one","pages":[
		["kraken","It took the line, the anchor and his hat. Then it held the hat up to the light, turned it around, and gave it back."],
		["finn","\"So that is where mine went,\" said Finn, when he heard. \"Both times.\""]]},
	"ending":{"title":"Epilogue   •   Offline","pages":[
		["deep","The sea went flat. Then it stood up. It was older than the hills, and it had very heavy eyes."],
		["deep","\"PLEASE,\" it said, in a voice like a harbour. \"FOR TEN THOUSAND YEARS THEY CALL AND CALL. I ONLY WANT SOME QUIET.\""],
		["deep","He knew that feeling exactly. So he told it about the little hut, and the lake, and the trick with the phone."],
		["end","Now there are three of them by the fire most evenings. One of them has to sit in the water."],
		["harbour","On the board in Freewater harbour there is a name on the last line now. He asked if they could use a smaller font."],
		["end","Nobody says much. The fish are biting.\n\nThe End. The water is still there whenever you are."]]},
}

static func pages(id):
	return SCENES[id].pages
