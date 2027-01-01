extends RefCounted
# Progress on disk. Add new keys to DEFAULTS; never rename or remove one that has shipped.
const FILE="user://harbor.save"
const DEFAULTS={"boat":false,"rods":[0],"rod":0,"baits":[0,0,0,0],"bait":0,"wear":0.0,"hull":0.0,"scrap":[0,0,0,0,0,0,0,0,0,0],"bottom":false,"lost":0,"cleaned":0,"ping":0,"garden":0,"waters":{},"coins":200,"wood":0,"xp":0,"stage":0,"area":0,"away":0,"levels":[1,0,0],"up":{"bag":0,"boat":0,"hut":0},"chapter":0,"seen":[],"dry":[0,0,0,0,0],"open":false,"bag":[],"journal":{},"best":{},"rate":5,"boost":3,"yield":5,"orders":[0,0,0,0,0],"puzzle":[0,0,0,0,0],"quests":[[0,false,0],[0,false,0],[0,false,0],[0,false,0],[0,false,0],[0,false,0],[0,false,0],[0,false,0],[0,false,0],[0,false,0],[0,false,0],[0,false,0],[0,false,0],[0,false,0],[0,false,0]],"totals":[0,0,0,0,0],"hour":9.0,"passing":true,"weather":0,"spell":90.0,"sky":-1,"fires":0,"packs":true}

static func read(file=FILE):
	var data=DEFAULTS.duplicate(true)
	# The newest whole one counts. The phone may have died in the middle of writing.
	for name in [file,file+".new",file+".old"]:
		var loaded=look(name)
		if loaded==null:continue
		# Everyone who played before the pier existed already has the boat.
		if not loaded.has("boat"):loaded.boat=true
		data.merge(upgrade(loaded),true)
		break
	return data

# What is in a file, or null if it is missing, cut short or something else.
static func look(name):
	if not FileAccess.file_exists(name):return null
	var f=FileAccess.open(name,FileAccess.READ)
	# The first four bytes say how long the rest should be.
	if f==null or f.get_length()<12 or f.get_32()!=f.get_length()-4:return null
	f.seek(0)
	var loaded=f.get_var()
	return loaded if loaded is Dictionary and not loaded.is_empty() else null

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

# Written beside the old one, looked at, and only then put in its place. The one before is kept.
static func write(data,file=FILE):
	var f=FileAccess.open(file+".new",FileAccess.WRITE)
	if f==null:return false
	f.store_var(data)
	f.close()
	if look(file+".new")==null:return false
	if look(file)!=null:DirAccess.rename_absolute(file,file+".old")
	return DirAccess.rename_absolute(file+".new",file)==OK
