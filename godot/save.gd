extends RefCounted
# Progress on disk. Add new keys to DEFAULTS; never rename or remove one that has shipped.
const FILE="user://harbor.save"
const DEFAULTS={"boat":false,"rods":[0],"rod":0,"baits":[0,0,0,0],"bait":0,"wear":0.0,"hull":0.0,"scrap":[0,0,0,0,0,0,0,0,0,0],"bottom":false,"lost":0,"cleaned":0,"ping":0,"garden":0,"waters":{},"coins":200,"wood":0,"xp":0,"stage":0,"area":0,"away":0,"levels":[1,0,0],"up":{"bag":0,"boat":0,"hut":0},"chapter":0,"seen":[],"dry":[0,0,0,0,0],"open":false,"bag":[],"journal":{},"best":{},"rate":5,"boost":3,"yield":5,"orders":[0,0,0,0,0],"puzzle":[0,0,0,0,0],"quests":[[0,false,0],[0,false,0],[0,false,0],[0,false,0],[0,false,0],[0,false,0],[0,false,0],[0,false,0],[0,false,0],[0,false,0],[0,false,0],[0,false,0],[0,false,0],[0,false,0],[0,false,0]],"totals":[0,0,0,0,0],"hour":9.0,"passing":true,"fires":0,"packs":true}

static func read():
	var data=DEFAULTS.duplicate(true)
	if FileAccess.file_exists(FILE):
		var f=FileAccess.open(FILE,FileAccess.READ)
		if f:
			var loaded=f.get_var()
			if loaded is Dictionary:
				# Everyone who played before the pier existed already has the boat.
				if not loaded.has("boat"):loaded.boat=true
				data.merge(upgrade(loaded),true)
	return data

# Saves from before the story keep every water and building they had.
static func upgrade(old):
	if not old.has("chapter"):
		var built=old.get("levels",[0,0,0])
		old.chapter=4
		old.seen=["prologue","finn","ch2","ch3","ch4"]
		old.up={"bag":1,"boat":2,"hut":2 if built[0] else 0}
		old.levels=[1,built[1],built[2]]
	# There used to be three bags: backpack, duffel bag and chest. Now there are seven.
	if not old.has("packs"):
		old.packs=true
		if old.has("up"):old.up.bag=[3,5,6][clampi(old.up.get("bag",0),0,2)]
	# What he had already dragged up counts as cleaned.
	if not old.has("cleaned"):
		old.cleaned=0
		for n in old.get("scrap",[]):old.cleaned+=n
	for key in ["orders","totals","dry"]:
		while old.has(key) and old[key].size()<5:old[key].append(0)
	return old

static func write(data):
	var f=FileAccess.open(FILE,FileAccess.WRITE)
	if f:f.store_var(data)
	return f!=null
