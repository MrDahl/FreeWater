extends RefCounted
# The weather. Nobody decides it, and no two days are alike: a throw of the dice says what comes next and for how long.
# Every fish bites in all of it, and each likes one kind a little better.
enum {CLEAR,CLOUDS,RAIN,STORM,FOG}
const ODDS=[28.,18.,24.,14.,16.]
const SPELL=[60.,260.] # Seconds
const KEEN=1.5
const NAMES=["Clear","Clouds","Rain","Storm","Fog"]
const ICONS=["day","clouds","rain","storm","fog"]
const COMES=["The sky clears.","Clouds drift in.","It starts to rain.","A storm rolls in over the water.","Fog settles over the water."]
const WORDS=["in clear weather","under clouds","in the rain","in a storm","in fog"]
# The light, how much falls, how thick the air is, and how much the boat rocks.
const LOOK=[
	{"tint":"ffffff","fall":0.,"fog":0.,"rock":0.},
	{"tint":"dfe4e8","fall":0.,"fog":0.,"rock":.15},
	{"tint":"bccad3","fall":.5,"fog":.12,"rock":.4},
	{"tint":"8f9eb0","fall":1.,"fog":.2,"rock":1.7},
	{"tint":"e3e9e8","fall":0.,"fog":1.,"rock":-.3},
]
const SNOW=2 # In the mountains it falls as snow

static func snowy(kind,area):return area==SNOW and kind in [RAIN,STORM]
static func title(kind,area):return ("Snow" if kind==RAIN else "Snowstorm") if snowy(kind,area) else NAMES[kind]
static func icon(kind,area):return "snow" if snowy(kind,area) else ICONS[kind]
static func comes(kind,area):return ("It starts to snow." if kind==RAIN else "A snowstorm comes down from the peaks.") if snowy(kind,area) else COMES[kind]
static func words(kind,area):return ("in falling snow" if kind==RAIN else "in a snowstorm") if snowy(kind,area) else WORDS[kind]

# Anything but what it is now.
static func roll(data,dice):
	var odds=PackedFloat32Array(ODDS)
	odds[data.weather]=0
	data.weather=dice.rand_weighted(odds)
	data.spell=dice.randf_range(SPELL[0],SPELL[1])

# Lets time go by. Returns whether the weather turned.
static func pass_time(data,dt,dice):
	if data.sky>=0:
		var turned=data.weather!=data.sky
		data.weather=data.sky
		return turned
	data.spell-=dt
	if data.spell>0:return false
	roll(data,dice)
	return true
