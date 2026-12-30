extends GutTest
## Los .tres tienen que coincidir con los CSV: si no, alguien editó un CSV y no
## corrió tools/import_balance.gd.


func test_resources_match_csv() -> void:
	var importer := BalanceImporter.new()
	var fresh: Dictionary[String, Resource] = importer.build_all()
	assert_eq(importer.errors, PackedStringArray(), "Los CSV se leen sin errores")
	assert_eq(fresh.size(), 9)
	for path: String in fresh:
		var saved: Resource = load(path)
		for property: Dictionary in fresh[path].get_property_list():
			if property["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
				var key: String = property["name"]
				assert_eq(saved.get(key), fresh[path].get(key), "%s:%s" % [path, key])


func test_known_values() -> void:
	assert_eq(Balance.MOVEMENT.dash_charges_max, 2)
	assert_eq(Balance.GRAPPLE.cooldown, 8.0)
	assert_almost_eq(Balance.HEAVY_PISTOL.damage * Balance.HEAVY_PISTOL.headshot_multiplier,
		125.0, 0.001, "Un tiro a la cabeza mata justo")
	assert_true(Balance.RIFLE.automatic)
	assert_false(Balance.HEAVY_PISTOL.automatic)


func test_network_tickrate_matches_project() -> void:
	assert_eq(Engine.physics_ticks_per_second, Balance.NETWORK.tickrate)
	assert_eq(NetworkTime.tickrate, Balance.NETWORK.tickrate)


func test_fingerprint_is_stable() -> void:
	assert_eq(Balance.fingerprint(), Balance.fingerprint())
	assert_eq(Balance.fingerprint().length(), 16)
