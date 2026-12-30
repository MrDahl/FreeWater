extends RefCounted
# What time it is in the game. It runs only while he is outside, and never asks the phone's clock.
# Every fish bites at every hour. Each has one part of the day when it bites more.
const HOUR=40. # Real seconds in one hour of the game, so a whole day takes 16 minutes
const PARTS=["at dawn","by day","at dusk","at night"]
const STARTS=[5.,8.,18.,21.]
# Where a rest by the fire ends.
const WAKE=[5.6,11.,18.8,22.5]
const ARRIVE=["The sun comes up.","The mist is gone. It is day.","The light turns gold. Dusk is here.","Night falls over the water."]
const KEEN=1.7

static func part(hour):
	if hour<STARTS[0] or hour>=STARTS[3]:return 3
	for i in 3:
		if hour<STARTS[i+1]:return i
	return 3

# From 0 in daylight to 1 in the middle of the night.
static func dark(hour):
	return clampf(maxf(smoothstep(18.6,21.6,hour),1.-smoothstep(4.4,6.8,hour)),0,1)

# The colour of the light, laid over everything.
const TINTS=[[0.,"4c5f96"],[4.3,"4f6299"],[5.6,"c39aa8"],[6.8,"ffdcc4"],[8.6,"ffffff"],[16.5,"ffffff"],[18.8,"ffcb94"],[20.2,"c08a94"],[21.8,"5a689e"],[24.,"4c5f96"]]
static func tint(hour):
	for i in TINTS.size()-1:
		if hour<=TINTS[i+1][0]:
			return Color(TINTS[i][1]).lerp(Color(TINTS[i+1][1]),inverse_lerp(TINTS[i][0],TINTS[i+1][0],hour))
	return Color(TINTS[0][1])
