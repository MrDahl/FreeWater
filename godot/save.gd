extends RefCounted
# Progress on disk. Add new keys to DEFAULTS; never rename or remove one that has shipped.
const FILE="user://harbor.save"
const DEFAULTS={"boat":false,"rods":[0],"rod":0,"baits":[0,0,0,0],"bait":0,"wear":0.0,"waters":{},"coins":10000,"wood":0,"xp":0,"stage":0,"area":0,"levels":[0,0,0],"bag":[],"journal":{},"best":{},"rate":5,"boost":3,"yield":5,"orders":[0,0,0,0],"totals":[0,0,0,0]}

static func read():
	var data=DEFAULTS.duplicate(true)
	if FileAccess.file_exists(FILE):
		var f=FileAccess.open(FILE,FileAccess.READ)
		if f:
			var loaded=f.get_var()
			if loaded is Dictionary:
				# Everyone who played before the pier existed already has the boat.
				if not loaded.has("boat"):loaded.boat=true
				data.merge(loaded,true)
	return data

static func write(data):
	var f=FileAccess.open(FILE,FileAccess.WRITE)
	if f:f.store_var(data)
	return f!=null
