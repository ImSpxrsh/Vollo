class_name StoryCampaign
extends RefCounted

const TITLE := "The Lantern Road"
const CHAPTERS := [
	{
		"name": "The Last Light",
		"opening": "A storm takes out every lantern on the road home. Voll rolls out with the last light from the farm.",
		"hint": "Build floors in the gaps to carry the light to the first signal flag.",
		"ending": "The farm lantern catches. A light answers from the far side of the woods.",
		"reward": 18,
		"objects": [
			{"k": "coin", "x": 750, "y": 426}, {"k": "coin", "x": 990, "y": 426},
			{"k": "ground", "x": 1090, "y": 460, "w": 490},
			{"k": "coin", "x": 1350, "y": 426}, {"k": "shield", "x": 1490, "y": 426},
			{"k": "coin", "x": 1690, "y": 426},
			{"k": "ground", "x": 1800, "y": 460, "w": 385},
			{"k": "coin", "x": 2090, "y": 426}, {"k": "coin", "x": 2285, "y": 426},
			{"k": "ground", "x": 2410, "y": 460, "w": 660},
			{"k": "coin", "x": 2550, "y": 426}, {"k": "finish", "x": 2820},
		],
	},
	{
		"name": "Briar Crossing",
		"opening": "The light leads Voll to the keeper's cottage. Briars have split the path and buried the next signal.",
		"hint": "Place trampolines ahead of the red walls. Catch the landing with a floor.",
		"ending": "The keeper trims back the briars. Beyond them, the mill wheel has gone quiet.",
		"reward": 22,
		"objects": [
			{"k": "shield", "x": 720, "y": 426},
			{"k": "ground", "x": 1100, "y": 460, "w": 640},
			{"k": "low_wall", "x": 1310, "h": 0.65},
			{"k": "coin", "x": 1260, "y": 240}, {"k": "coin", "x": 1350, "y": 220},
			{"k": "coin", "x": 1610, "y": 426},
			{"k": "ground", "x": 1990, "y": 460, "w": 600},
			{"k": "low_wall", "x": 2250, "h": 0.74},
			{"k": "coin", "x": 2200, "y": 230}, {"k": "coin", "x": 2290, "y": 205},
			{"k": "coin", "x": 2500, "y": 426},
			{"k": "ground", "x": 2870, "y": 460, "w": 650},
			{"k": "coin", "x": 2960, "y": 426}, {"k": "finish", "x": 3250},
		],
	},
	{
		"name": "The Quiet Mill",
		"opening": "The wheel is jammed. Voll follows the creaking catwalks to the old sluice gate.",
		"hint": "Use floors beneath hanging beams and save a bounce for the guard on the far catwalk.",
		"ending": "Water rushes back under the wheel. The mill lantern points up toward the ridge.",
		"reward": 26,
		"objects": [
			{"k": "slowmo", "x": 770, "y": 426}, {"k": "hang_wall", "x": 985, "h": 0.92},
			{"k": "coin", "x": 1000, "y": 426},
			{"k": "ground", "x": 1140, "y": 460, "w": 520},
			{"k": "coin", "x": 1440, "y": 426}, {"k": "shield", "x": 1520, "y": 426},
			{"k": "coin", "x": 1810, "y": 426}, {"k": "hang_wall", "x": 1880, "h": 0.82},
			{"k": "ground", "x": 1995, "y": 460, "w": 625},
			{"k": "enemy", "x": 2310, "y": 406, "bob": 38},
			{"k": "coin", "x": 2280, "y": 260}, {"k": "coin", "x": 2460, "y": 290},
			{"k": "ground", "x": 2940, "y": 460, "w": 680},
			{"k": "coin", "x": 3040, "y": 426}, {"k": "finish", "x": 3450},
		],
	},
	{
		"name": "Beacon Ridge",
		"opening": "One signal can bring the whole valley home. Voll rolls toward the ridge before the fog closes in.",
		"hint": "Build low under the first beam, then bounce over the spikes and the ridge wall.",
		"ending": "The beacon takes Voll's spark. One by one, every lantern on the road home lights up.",
		"reward": 34,
		"objects": [
			{"k": "hang_wall", "x": 1030, "h": 0.93}, {"k": "coin", "x": 985, "y": 426},
			{"k": "ground", "x": 1155, "y": 460, "w": 580},
			{"k": "coin", "x": 1380, "y": 426}, {"k": "shield", "x": 1540, "y": 426},
			{"k": "spikes_low", "x": 1770, "n": 2, "gy": 500},
			{"k": "coin", "x": 1775, "y": 205}, {"k": "coin", "x": 1880, "y": 245},
			{"k": "ground", "x": 1980, "y": 460, "w": 675},
			{"k": "slowmo", "x": 2110, "y": 426}, {"k": "low_wall", "x": 2370, "h": 0.86},
			{"k": "coin", "x": 2310, "y": 215}, {"k": "coin", "x": 2440, "y": 195},
			{"k": "ground", "x": 2970, "y": 460, "w": 960},
			{"k": "grump", "x": 3230, "y": 407, "patrol": 68},
			{"k": "coin", "x": 3450, "y": 426}, {"k": "finish", "x": 3710},
		],
	},
]

static func has_chapter(chapter: int) -> bool:
	return chapter >= 0 and chapter < CHAPTERS.size()

static func make_map(chapter: int) -> Dictionary:
	var entry: Dictionary = CHAPTERS[chapter]
	return {"name": entry.name, "objects": entry.objects}
