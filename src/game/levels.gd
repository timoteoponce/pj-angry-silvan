extends RefCounted
## Level definitions. Ground surface is y = 0 (up is negative y), the slingshot stands at x = 0.
## Items: blocks {t:"block", mat, x, y, w, h} (centre), bugs {t:"bug", x, y, r, v}, rocks {t:"rock"} (static).

enum { S, U, E, P, L_ }  # Silvan, Ulises, Emilia, Pipo, Luna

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
	return [_l1(), _l2(), _l3(), _l4(), _l5(), _l6(), _l7(), _l8(), _l9(), _l10(),
		_l11(), _l12(), _l13(), _l14(), _l15(), _l16(), _l17()].map(_scaled)


static func _scaled(d: Dictionary) -> Dictionary:
	d.width = d.width * K
	for it in d["items"]:
		for k in ["x", "y", "w", "h", "r"]:
			if it.has(k):
				it[k] = it[k] * K
	return d


static func count() -> int:
	return 17


static func _l1() -> Dictionary:
	var L := []
	var top := frame(L, "wood", 1250, 0, 200, 110)
	bug(L, 1250, 0, 26)
	bug(L, 1250, top, 28)
	var box := blk(L, "wood", 1520, 0, 70, 70)
	bug(L, 1520, box, 24)
	return {"name": "First Flight", "theme": "meadow", "hint": "Pull back and let go! Pop every Grumblebug.", "birds": [S, S, S], "width": 1750, "items": L}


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
	return {"name": "Loud Neighbour", "theme": "meadow", "hint": "Ulises is here! Tap mid-air for his HA-HA blast.", "birds": [U, U, S], "width": 1900, "items": L}


static func _l3() -> Dictionary:
	var L := []
	for x in [1150.0, 1450.0, 1750.0]:
		var y := frame(L, "ice", x, 0, 130, 100)
		bug(L, x, 0, 24)
		bug(L, x, y, 26)
	return {"name": "Spellbook", "theme": "autumn", "hint": "Emilia splits into three. Tap mid-air!", "birds": [E, E, E], "width": 2000, "items": L}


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
	return {"name": "Stone Wall", "theme": "autumn", "hint": "Stone is tough. Silvan's TANTRUM DASH punches through!", "birds": [S, U, E], "width": 1750, "items": L}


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
	return {"name": "Kaboom!", "theme": "desert", "hint": "Red crates go BOOM when hit.", "birds": [S, S, U], "width": 1950, "items": L}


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
	return {"name": "Tall Tower", "theme": "sunset", "hint": "Topple the tower!", "birds": [E, S, U, S], "width": 1850, "items": L}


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
	return {"name": "Hilltop Hideout", "theme": "meadow", "hint": "They're hiding up the hill. Aim high!", "birds": [U, E, S], "width": 1900, "items": L}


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
	return {"name": "Ice Palace", "theme": "snow", "hint": "Ice shatters easily. Spells everywhere!", "birds": [E, E, U], "width": 1950, "items": L}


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
	return {"name": "Boom Valley", "theme": "desert", "hint": "Chain reactions score big!", "birds": [S, U, E, S], "width": 2050, "items": L}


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
	return {"name": "King Grumble", "theme": "sunset", "hint": "The Grumblebug King has the berries. Get him!", "birds": [S, U, E, U, E], "width": 2100, "items": L}


static func _l11() -> Dictionary:
	var L := []
	for x in [1260.0, 1480.0, 1700.0]:
		var y := frame(L, "ice", x, 0, 150, 110)
		bug(L, x, 0, 24)
		if x == 1480.0:
			var y2 := frame(L, "ice", x, y, 130, 95)
			bug(L, x, y, 22)
			bug(L, x, y2, 26)
		else:
			bug(L, x, y, 22)
	return {"name": "Boing Boing", "theme": "snow", "hint": "Pipo is here! Tap mid-air to go BOING and bounce around.", "birds": [P, P, S, P], "width": 1950, "items": L}


static func _l12() -> Dictionary:
	var L := []
	var t1 := rock(L, 1230, -120, 240)
	var y := frame(L, "wood", 1230, t1, 160, 120)
	bug(L, 1230, t1, 26)
	bug(L, 1230, y, 24)
	blk(L, "boom", 1500, 0, 60, 60)
	bug(L, 1420, 0, 24)
	bug(L, 1580, 0, 24)
	var t2 := rock(L, 1770, -200, 240)
	y = frame(L, "stone", 1770, t2, 160, 110, "wood")
	bug(L, 1770, t2, 26, 1)
	blk(L, "wood", 1730, y, 30, 80)
	blk(L, "wood", 1810, y, 30, 80)
	blk(L, "wood", 1770, y - 80, 120, T)
	bug(L, 1770, y - 80 - T, 22)
	return {"name": "Cactus Canyon", "theme": "desert", "hint": "Bounce Pipo off the canyon walls!", "birds": [P, S, U, E, P], "width": 2050, "items": L}


static func _l13() -> Dictionary:
	var L := []
	var y := frame(L, "wood", 1300, 0, 230, 110)
	bug(L, 1300, 0, 26)
	var y2 := frame(L, "wood", 1300, y, 170, 100)
	bug(L, 1300, y, 24)
	bug(L, 1300, y2, 24)
	y = frame(L, "ice", 1620, 0, 230, 110)
	bug(L, 1620, 0, 26)
	blk(L, "wood", 1580, y, 40, 40)
	blk(L, "wood", 1660, y, 40, 40)
	bug(L, 1620, y, 22)
	return {"name": "Moonlight Mischief", "theme": "night", "hint": "Luna wakes up! Tap mid-air to spin a WHIRLWIND.", "birds": [L_, L_, E], "width": 1950, "items": L}


static func _l14() -> Dictionary:
	var L := []
	var t1 := rock(L, 1150, -160, 180)
	var t2 := rock(L, 1750, -160, 180)
	blk(L, "wood", 1450, -160, 470, T)
	bug(L, 1370, -160 - T, 24)
	bug(L, 1530, -160 - T, 24)
	blk(L, "boom", 1450, -160 - T, 50, 50)
	frame(L, "ice", 1450, 0, 180, 100)
	bug(L, 1450, 0, 28, 1)
	frame(L, "wood", 1150, t1, 120, 100)
	bug(L, 1150, t1, 24)
	var y := frame(L, "wood", 1750, t2, 120, 100)
	bug(L, 1750, t2, 24)
	bug(L, 1750, y, 22)
	return {"name": "Leafy Bridge", "theme": "autumn", "hint": "Knock out the bridge and they all tumble down.", "birds": [L_, U, P, S, L_], "width": 2050, "items": L}


static func _l15() -> Dictionary:
	var L := []
	var steps := [[1150.0, -80.0], [1450.0, -180.0], [1760.0, -280.0]]
	for i in steps.size():
		var x: float = steps[i][0]
		var top := rock(L, x, steps[i][1], 210)
		var y := frame(L, "ice", x, top, 140, 110)
		bug(L, x, top, 24, 1 if i == 2 else 0)
		var y2 := frame(L, "ice", x, y, 110, 90)
		bug(L, x, y2, 22)
	return {"name": "Frozen Peaks", "theme": "snow", "hint": "Up and up the icy mountain!", "birds": [E, P, L_, U, S], "width": 2100, "items": L}


static func _l16() -> Dictionary:
	var L := []
	var y := 0.0
	var mats := ["stone", "wood", "ice", "wood", "ice"]
	for i in mats.size():
		var floor_y := y
		y = frame(L, mats[i], 1500, y, 170, 100, "wood" if mats[i] == "stone" else "")
		bug(L, 1500, floor_y, 24 if i < 4 else 22, 1 if i == 0 else 0)
	bug(L, 1500, y, 30)
	blk(L, "boom", 1230, 0, 56, 56)
	bug(L, 1230, -56, 24)
	frame(L, "wood", 1790, 0, 140, 100)
	bug(L, 1790, 0, 26)
	return {"name": "Sky Tower", "theme": "meadow", "hint": "The tallest tower yet. TIMBER!", "birds": [S, U, E, P, L_], "width": 2050, "items": L}


static func _l17() -> Dictionary:
	var L := []
	# moat towers
	for x in [1100.0, 1900.0]:
		var y := frame(L, "stone", x, 0, 140, 130)
		bug(L, x, 0, 26, 1)
		blk(L, "boom", x, y, 50, 50)
	# the royal keep
	var y := frame(L, "stone", 1500, 0, 380, 140, "wood")
	bug(L, 1420, 0, 28, 1)
	bug(L, 1580, 0, 28, 1)
	blk(L, "boom", 1500, 0, 56, 56)
	var y2 := frame(L, "wood", 1500, y, 280, 120, "stone")
	bug(L, 1500, y, 46, 2)
	var y3 := frame(L, "ice", 1440, y2, 130, 100)
	bug(L, 1440, y2, 24)
	bug(L, 1440, y3, 22)
	blk(L, "wood", 1580, y2, 40, 100)
	bug(L, 1580, y2 - 100, 22)
	return {"name": "Royal Rumble", "theme": "night", "hint": "The King is back with his guards. Everyone, GO!", "birds": [S, U, E, P, L_, S], "width": 2150, "items": L}
