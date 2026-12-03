extends RefCounted
## Scene themes: the palette, lighting and props for each kind of place a level happens in.
## `tint` is applied to the whole world (CanvasModulate) for time-of-day lighting; the sky is
## drawn on its own layer and is not tinted.

const DEFAULT := "meadow"

const ALL := {
	"meadow": {
		"sky": [Color(0.22, 0.5, 0.9), Color(0.5, 0.74, 0.97), Color(0.86, 0.94, 1.0)],
		"sun": Color(1, 0.93, 0.55), "sun_pos": Vector2(0.8, 0.17), "sun_r": 68.0, "night": false,
		"cloud": Color(1, 1, 1), "cloud_shade": Color(0.8, 0.86, 0.95),
		"haze": Color(0.8, 0.89, 0.98),
		"mtn": [Color(0.63, 0.69, 0.85), Color(0.48, 0.54, 0.73)], "snowcap": true, "mesa": false,
		"hills_far": Color(0.5, 0.73, 0.52), "hills_near": Color(0.38, 0.65, 0.32),
		"trees": "leafy", "leaf": [Color(0.22, 0.52, 0.22), Color(0.36, 0.64, 0.24)], "fruit": true,
		"ground": "grass", "grass": Color(0.36, 0.72, 0.26), "soil": [Color(0.56, 0.37, 0.21), Color(0.36, 0.22, 0.12)],
		"rock": [Color(0.55, 0.53, 0.55), Color(0.38, 0.36, 0.4)],
		"tint": Color(1, 1, 1), "windmills": true, "balloon": true, "flocks": true,
		"critters": "butterflies", "particles": "pollen", "flowers": true,
	},
	"autumn": {
		"sky": [Color(0.3, 0.52, 0.84), Color(0.66, 0.77, 0.92), Color(0.98, 0.9, 0.78)],
		"sun": Color(1, 0.86, 0.5), "sun_pos": Vector2(0.75, 0.22), "sun_r": 66.0, "night": false,
		"cloud": Color(1, 0.98, 0.95), "cloud_shade": Color(0.88, 0.84, 0.82),
		"haze": Color(0.95, 0.88, 0.78),
		"mtn": [Color(0.68, 0.66, 0.78), Color(0.52, 0.5, 0.64)], "snowcap": true, "mesa": false,
		"hills_far": Color(0.74, 0.66, 0.42), "hills_near": Color(0.62, 0.58, 0.28),
		"trees": "autumn", "leaf": [Color(0.86, 0.42, 0.12), Color(0.95, 0.7, 0.18), Color(0.75, 0.22, 0.12)], "fruit": false,
		"ground": "grass", "grass": Color(0.58, 0.66, 0.24), "soil": [Color(0.56, 0.36, 0.2), Color(0.34, 0.2, 0.11)],
		"rock": [Color(0.58, 0.54, 0.52), Color(0.4, 0.36, 0.36)],
		"tint": Color(1, 0.97, 0.92), "windmills": true, "balloon": true, "flocks": true,
		"critters": "butterflies", "particles": "leaves", "flowers": false,
	},
	"desert": {
		"sky": [Color(0.16, 0.45, 0.88), Color(0.5, 0.72, 0.95), Color(1.0, 0.92, 0.76)],
		"sun": Color(1, 0.97, 0.75), "sun_pos": Vector2(0.62, 0.12), "sun_r": 58.0, "night": false,
		"cloud": Color(1, 1, 1, 0.85), "cloud_shade": Color(0.95, 0.88, 0.82, 0.85),
		"haze": Color(0.98, 0.88, 0.72),
		"mtn": [Color(0.86, 0.55, 0.4), Color(0.66, 0.38, 0.3)], "snowcap": false, "mesa": true,
		"hills_far": Color(0.93, 0.78, 0.52), "hills_near": Color(0.9, 0.72, 0.45),
		"trees": "cactus", "leaf": [Color(0.3, 0.58, 0.32), Color(0.42, 0.68, 0.38)], "fruit": false,
		"ground": "sand", "grass": Color(0.95, 0.82, 0.55), "soil": [Color(0.86, 0.62, 0.38), Color(0.64, 0.4, 0.24)],
		"rock": [Color(0.8, 0.48, 0.32), Color(0.58, 0.3, 0.22)],
		"tint": Color(1, 0.98, 0.93), "windmills": false, "balloon": true, "flocks": false,
		"critters": "tumbleweeds", "particles": "dust", "flowers": false,
	},
	"snow": {
		"sky": [Color(0.34, 0.55, 0.85), Color(0.66, 0.8, 0.95), Color(0.93, 0.96, 1.0)],
		"sun": Color(1, 0.98, 0.85), "sun_pos": Vector2(0.25, 0.2), "sun_r": 56.0, "night": false,
		"cloud": Color(1, 1, 1), "cloud_shade": Color(0.82, 0.87, 0.95),
		"haze": Color(0.9, 0.94, 1.0),
		"mtn": [Color(0.86, 0.9, 0.98), Color(0.6, 0.67, 0.82)], "snowcap": true, "mesa": false,
		"hills_far": Color(0.86, 0.91, 0.98), "hills_near": Color(0.8, 0.87, 0.96),
		"trees": "snowpine", "leaf": [Color(0.16, 0.38, 0.3), Color(0.22, 0.46, 0.34)], "fruit": false,
		"ground": "snow", "grass": Color(0.96, 0.98, 1.0), "soil": [Color(0.5, 0.48, 0.55), Color(0.3, 0.3, 0.38)],
		"rock": [Color(0.55, 0.6, 0.7), Color(0.38, 0.42, 0.52)],
		"tint": Color(0.97, 0.98, 1.0), "windmills": false, "balloon": false, "flocks": true,
		"critters": "none", "particles": "snow", "flowers": false,
	},
	"sunset": {
		"sky": [Color(0.24, 0.18, 0.48), Color(0.92, 0.46, 0.42), Color(1.0, 0.8, 0.45)],
		"sun": Color(1, 0.68, 0.3), "sun_pos": Vector2(0.7, 0.62), "sun_r": 110.0, "night": false,
		"cloud": Color(1, 0.72, 0.6), "cloud_shade": Color(0.68, 0.38, 0.5),
		"haze": Color(1.0, 0.68, 0.5),
		"mtn": [Color(0.6, 0.4, 0.55), Color(0.4, 0.27, 0.45)], "snowcap": true, "mesa": false,
		"hills_far": Color(0.62, 0.48, 0.5), "hills_near": Color(0.46, 0.5, 0.32),
		"trees": "leafy", "leaf": [Color(0.24, 0.42, 0.2), Color(0.38, 0.52, 0.22)], "fruit": true,
		"ground": "grass", "grass": Color(0.42, 0.66, 0.24), "soil": [Color(0.56, 0.36, 0.22), Color(0.34, 0.2, 0.12)],
		"rock": [Color(0.56, 0.48, 0.5), Color(0.38, 0.3, 0.36)],
		"tint": Color(1, 0.86, 0.76), "windmills": true, "balloon": true, "flocks": true,
		"critters": "butterflies", "particles": "pollen", "flowers": true,
	},
	"night": {
		"sky": [Color(0.02, 0.03, 0.12), Color(0.07, 0.11, 0.28), Color(0.2, 0.24, 0.45)],
		"sun": Color(0.96, 0.96, 0.86), "sun_pos": Vector2(0.78, 0.16), "sun_r": 50.0, "night": true,
		"cloud": Color(0.36, 0.4, 0.58), "cloud_shade": Color(0.22, 0.25, 0.4),
		"haze": Color(0.3, 0.36, 0.6),
		"mtn": [Color(0.42, 0.46, 0.66), Color(0.3, 0.33, 0.52)], "snowcap": true, "mesa": false,
		"hills_far": Color(0.3, 0.46, 0.5), "hills_near": Color(0.26, 0.44, 0.32),
		"trees": "leafy", "leaf": [Color(0.18, 0.4, 0.26), Color(0.26, 0.5, 0.3)], "fruit": false,
		"ground": "grass", "grass": Color(0.3, 0.6, 0.3), "soil": [Color(0.5, 0.36, 0.26), Color(0.3, 0.2, 0.14)],
		"rock": [Color(0.5, 0.5, 0.58), Color(0.34, 0.34, 0.44)],
		"tint": Color(0.56, 0.62, 0.9), "windmills": true, "balloon": false, "flocks": false,
		"critters": "fireflies", "particles": "none", "flowers": false,
	},
}


static func get_theme(name: String) -> Dictionary:
	return ALL.get(name, ALL[DEFAULT])
