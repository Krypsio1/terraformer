extends Node

var stone_ore: StoneOre
var basic_wood: BasicWood
var organic_matter: OrganicMatter
var wooden_axe: WoodenAxe

func _ready():
	stone_ore = StoneOre.new()
	basic_wood = BasicWood.new()
	organic_matter = OrganicMatter.new()
	wooden_axe = WoodenAxe.new()
