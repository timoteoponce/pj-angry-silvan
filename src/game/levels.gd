extends RefCounted
## Level definitions. Ground surface is y = 0 (up is negative y), the slingshot stands at x = 0.
## Items: blocks {t:"block", mat, x, y, w, h} (centre), bugs {t:"bug", x, y, r, v}, rocks {t:"rock"} (static).

enum { S, U, E }  # Silvan, Ulises, Emilia

const T := 22.0  # plank / post thickness


static func blk(L: Array, mat: String, x: float, bottom: float, w: float, h: float) -> float:
	L.append({"t": "block", "mat": mat, "x": x, "y": bottom - h / 2.0, "w": w, "h": h})
	return bottom - h


## Two posts and a plank on top. Returns the top y of the plank.
static func frame(L: Array, mat: String, x: float, bottom: float, width: float, height: float, roof := "") -> float:
	blk(L, mat, x - width / 2.0 + T / 2.0, bottom, T, height)
	blk(L, mat, x + width / 2.0 - T / 2.0, bottom, T, height)
	return blk(L, roof if roof != "" else mat, x, bottom - height, width, T)


static func bug(L: Array, x: float, bottom: float, r := 26.0, v := 0) -> void:
	L.append({"t": "bug", "x": x, "y": bottom - r - 0.5, "r": r, "v": v})


## Static rock plateau whose top surface is at `top` (negative = above ground).
static func rock(L: Array, x: float, top: float, w: float) -> float:
	var h := -top + 40.0
	L.append({"t": "rock", "x": x, "y": top + h / 2.0, "w": w, "h": h})
	return top


const K := 1.25  # world scale applied to every level (bigger, chunkier pieces)


static func all() -> Array:
	return [_l1(), _l2(), _l3(), _l4(), _l5(), _l6(), _l7(), _l8(), _l9(), _l10()].map(_scaled)


static func _scaled(d: Dictionary) -> Dictionary:
	d.width = d.width * K
	for it in d["items"]:
		for k in ["x", "y", "w", "h", "r"]:
			if it.has(k):
				it[k] = it[k] * K
	return d


static func count() -> int:
	return 10


static func _l1() -> Dictionary:
	var L := []
	var top := frame(L, "wood", 1250, 0, 200, 110)
	bug(L, 1250, 0, 26)
	bug(L, 1250, top, 28)
	var box := blk(L, "wood", 1520, 0, 70, 70)
	bug(L, 1520, box, 24)
	return {"name": "First Flight", "hint": "Pull back and let go! Pop every Grumblebug.", "birds": [S, S, S], "width": 1750, "items": L}


static func _l2() -> Dictionary:
	var L := []
	var y := frame(L, "wood", 1350, 0, 260, 120)
	bug(L, 1350, 0, 28)
	y = frame(L, "wood", 1350, y, 260, 110)
	bug(L, 1310, y + 110, 24)
	blk(L, "ice", 1400, y + 110, 40, 60)
	bug(L, 1350, y, 30)
	blk(L, "wood", 1650, 0, 30, 160)
	blk(L, "wood", 1650, -160, 140, T)
	bug(L, 1650, -160 - T, 24)
	return {"name": "Loud Neighbour", "hint": "Ulises is here! Tap mid-air for his HA-HA blast.", "birds": [U, U, S], "width": 1900, "items": L}


static func _l3() -> Dictionary:
	var L := []
	for x in [1150.0, 1450.0, 1750.0]:
		var y := frame(L, "ice", x, 0, 130, 100)
		bug(L, x, 0, 24)
		bug(L, x, y, 26)
	return {"name": "Spellbook", "hint": "Emilia splits into three. Tap mid-air!", "birds": [E, E, E], "width": 2000, "items": L}


static func _l4() -> Dictionary:
	var L := []
	blk(L, "stone", 1050, 0, 40, 180)
	var y := frame(L, "wood", 1400, 0, 320, 130)
	bug(L, 1340, 0, 28)
	blk(L, "ice", 1460, 0, 50, 50)
	bug(L, 1460, -50, 22)
	y = frame(L, "stone", 1400, y, 240, 100, "wood")
	bug(L, 1400, y + 100, 28, 1)
	bug(L, 1400, y, 26)
	return {"name": "Stone Wall", "hint": "Stone is tough. Silvan's TANTRUM DASH punches through!", "birds": [S, U, E], "width": 1750, "items": L}


static func _l5() -> Dictionary:
	var L := []
	var y := frame(L, "wood", 1350, 0, 280, 130)
	blk(L, "boom", 1350, 0, 64, 64)
	bug(L, 1270, 0, 24)
	bug(L, 1430, 0, 24)
	y = frame(L, "wood", 1350, y, 200, 110)
	bug(L, 1350, y + 110, 26)
	bug(L, 1350, y, 28)
	blk(L, "boom", 1700, 0, 60, 60)
	blk(L, "wood", 1790, 0, T, 140)
	bug(L, 1700, -60, 26)
	return {"name": "Kaboom!", "hint": "Red crates go BOOM when hit.", "birds": [S, S, U], "width": 1950, "items": L}


static func _l6() -> Dictionary:
	var L := []
	var y := 0.0
	var mats := ["wood", "ice", "wood", "ice"]
	for i in 4:
		var floor_y := y
		y = frame(L, mats[i], 1550, y, 150, 105)
		bug(L, 1550, floor_y, 24 if i < 3 else 22)
	bug(L, 1550, y, 28)
	frame(L, "stone", 1300, 0, 120, 90)
	bug(L, 1300, -112, 24)
	return {"name": "Tall Tower", "hint": "Topple the tower!", "birds": [E, S, U, S], "width": 1850, "items": L}


static func _l7() -> Dictionary:
	var L := []
	var top := rock(L, 1500, -220, 560)
	var y := frame(L, "wood", 1400, top, 180, 110)
	bug(L, 1400, top, 26)
	bug(L, 1400, y, 26)
	y = frame(L, "ice", 1620, top, 160, 130)
	bug(L, 1620, top, 28, 1)
	blk(L, "boom", 1620, y, 50, 50)
	rock(L, 1050, -80, 160)
	blk(L, "wood", 1050, -80, 110, T)
	bug(L, 1050, -80 - T, 24)
	return {"name": "Hilltop Hideout", "hint": "They're hiding up the hill. Aim high!", "birds": [U, E, S], "width": 1900, "items": L}


static func _l8() -> Dictionary:
	var L := []
	for x in [1250.0, 1470.0, 1690.0]:
		frame(L, "ice", x, 0, 200, 120)
		bug(L, x, 0, 26)
	var row := -142.0
	for x in [1360.0, 1580.0]:
		frame(L, "ice", x, row, 200, 110)
		bug(L, x, row, 24)
	var y := frame(L, "ice", 1470, row - 132, 200, 100, "wood")
	bug(L, 1470, row - 132, 26, 1)
	bug(L, 1470, y, 30)
	return {"name": "Ice Palace", "hint": "Ice shatters easily. Spells everywhere!", "birds": [E, E, U], "width": 1950, "items": L}


static func _l9() -> Dictionary:
	var L := []
	var t1 := rock(L, 1200, -150, 200)
	var t2 := rock(L, 1800, -150, 200)
	blk(L, "wood", 1500, -150, 440, T)
	blk(L, "boom", 1500, -150 - T, 60, 60)
	bug(L, 1420, -150 - T, 24)
	bug(L, 1580, -150 - T, 24)
	var y := frame(L, "stone", 1200, t1, 140, 110, "wood")
	bug(L, 1200, t1, 26, 1)
	bug(L, 1200, y, 24)
	y = frame(L, "wood", 1800, t2, 140, 110)
	bug(L, 1800, t2, 26)
	blk(L, "boom", 1800, y, 50, 50)
	bug(L, 1500, 0, 30)
	blk(L, "boom", 1600, 0, 56, 56)
	return {"name": "Boom Valley", "hint": "Chain reactions score big!", "birds": [S, U, E, S], "width": 2050, "items": L}


static func _l10() -> Dictionary:
	var L := []
	# outer walls
	frame(L, "stone", 1150, 0, 140, 120)
	bug(L, 1150, 0, 26, 1)
	frame(L, "stone", 1850, 0, 140, 120)
	bug(L, 1850, 0, 26, 1)
	# keep
	var y := frame(L, "wood", 1500, 0, 360, 140, "stone")
	bug(L, 1500, 0, 46, 2)
	blk(L, "boom", 1360, 0, 56, 56)
	blk(L, "boom", 1640, 0, 56, 56)
	var y2 := frame(L, "stone", 1500, y, 260, 120, "wood")
	bug(L, 1440, y, 26)
	bug(L, 1560, y, 26)
	var y3 := frame(L, "ice", 1500, y2, 160, 100)
	bug(L, 1500, y2, 26, 1)
	bug(L, 1500, y3, 28)
	return {"name": "King Grumble", "hint": "The Grumblebug King has the berries. Get him!", "birds": [S, U, E, U, E], "width": 2100, "items": L}
