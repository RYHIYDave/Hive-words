extends RefCounted

const D := preload("res://scripts/game_data.gd")
## Maps: each is a painted isometric background plus the real honey or crop
## plants that grow there. Flower kinds are dealt out over the field's flower
## spots in order, repeating. Every kind needs an entry in GUIDE (game_data.gd).

const LIST := [
	{
		"id": "meadow",
		"name": "Backyard Meadow",
		"place": "A lawn somebody had the sense not to spray.",
		"bg": "res://art/meadow.png",
		# The backyard follows the season: game_data.BLOOMS[SEASON].
		"seasonal": true,
		"flowers": ["dandelion", "clover"],
	},
	{
		"id": "forest",
		"name": "Forest Clearing",
		"place": "Fireweed and brambles move in wherever the trees open up.",
		"bg": "res://art/maps/forest.jpg",
		"flowers": ["fireweed", "blackberry", "vetch"],
	},
	{
		"id": "field",
		"name": "Open Field",
		"place": "Summer farmland: sunflowers, alfalfa and buckwheat.",
		"bg": "res://art/maps/field.jpg",
		"flowers": ["sunflower", "alfalfa", "buckwheat", "clover"],
	},
	{
		"id": "blueberry",
		"name": "Blueberry Farm",
		"place": "Rows of highbush blueberries in spring bloom.",
		"bg": "res://art/maps/blueberry.jpg",
		"flowers": ["blueberry", "blueberry", "clover"],
	},
	{
		"id": "watermelon",
		"name": "Watermelon Patch",
		"place": "Hot sand, sprawling vines, and melons that need a lot of bee visits.",
		"bg": "res://art/maps/watermelon.jpg",
		"flowers": ["watermelon", "watermelon", "vetch"],
	},
	{
		"id": "holly",
		"name": "Holly Grove",
		"place": "A Christmas grove. Those red berries started as spring flowers.",
		"bg": "res://art/maps/holly.jpg",
		"flowers": ["holly", "holly", "clover"],
	},
	{
		"id": "almond",
		"name": "California Almonds",
		"place": "Central Valley orchards in February: the biggest pollination job on Earth.",
		"bg": "res://art/maps/almond.jpg",
		"flowers": ["almond", "almond", "vetch"],
	},
	{
		"id": "orange",
		"name": "Florida Oranges",
		"place": "Orange blossom time, with saw palmetto at the grove's edge.",
		"bg": "res://art/maps/orange.jpg",
		"flowers": ["orange", "orange", "saw_palmetto"],
	},
]


static func get_map(id: String) -> Dictionary:
	for m in LIST:
		if m["id"] == id:
			return m
	return LIST[0]


## The plants growing on a map right now. Seasonal maps use what really blooms
## in the current season; the farm and orchard maps are set in their crop's bloom.
static func flowers_for(m: Dictionary) -> Array:
	if m.get("seasonal", false) and D.BLOOMS.has(D.SEASON):
		return D.BLOOMS[D.SEASON]
	return m["flowers"]
