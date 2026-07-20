extends TextureRect


var upgrade = null

func _ready() -> void:
	if upgrade:
		$ItemTexture.texture = load(UpgradeDb.UPGRADES[upgrade]["icon"])
