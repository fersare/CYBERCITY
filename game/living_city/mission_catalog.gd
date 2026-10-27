class_name MissionCatalog
extends RefCounted

const NewsCatalogScript = preload("res://living_city/news_catalog.gd")


static func build() -> Array:
	var result: Array = []
	for seed: Dictionary in NewsCatalogScript.mission_seeds():
		var mission_id: String = str(seed["mission_id"])
		result.append({
			"mission_id": mission_id,
			"title": str(seed["title"]),
			"description": str(seed["body"]),
			"source": str(seed["source"]),
			"probes": MissionInteractionCatalog.probes(mission_id),
			"source_news_id": "news_" + mission_id,
			"sector_id": str(seed["sector_id"]),
			"location_id": str(seed["location_id"]),
			"expires": false,
			"reliability": 65 + (result.size() * 7) % 31,
			"reward_credits": int(seed["reward"]),
			"stages": [
				{"stage_id":"investigate","label":"INVESTIGAR","objective":str(seed["objective"]),"location_id":str(seed["location_id"])},
				{"stage_id":"complication","label":"COMPLICACIÓN","objective":str(seed["complication"]),"location_id":str(seed["location_id"])},
				{"stage_id":"resolve","label":"RESOLVER","objective":"Elige a quién entregar la evidencia y acepta las consecuencias.","location_id":str(seed["location_id"])},
			],
			"optional": {"objective": str(seed["optional"]), "reward_credits": int(round(float(seed["reward"]) * 0.25))},
			"outcomes": [
				{"outcome_id":"public","label":"HACERLO PÚBLICO","reputation":2,"heat":1},
				{"outcome_id":"protected","label":"PROTEGER A LOS IMPLICADOS","reputation":1,"heat":-1},
			],
		})
	return result
