class_name PlayerAppearanceCatalog
extends RefCounted

const VERSION := 4
const IDS := {
	"masculine": ["ren", "dante", "noa", "axel"],
	"feminine": ["yuna", "mara", "lyra", "zuri"],
}
const DESIGNS := {
	"ren": {"label":"Ren","gender":"masculine","description":"Equipo táctico y líneas oscuras.","box":Rect2(110,260,688,1032),"contacts":[Vector2(329,1267),Vector2(604,1243)]},
	"dante": {"label":"Dante","gender":"masculine","description":"Abrigo estructurado y detalles burdeos.","box":Rect2(110,250,688,1032),"contacts":[Vector2(353,1269),Vector2(604,1243)]},
	"noa": {"label":"Noa","gender":"masculine","description":"Silueta ligera y prendas de corte limpio.","box":Rect2(110,250,688,1032),"contacts":[Vector2(379,1262),Vector2(561,1218)]},
	"axel": {"label":"Axel","gender":"masculine","description":"Chaqueta naranja y estilo urbano.","box":Rect2(110,250,688,1032),"contacts":[Vector2(363,1263),Vector2(607,1251)]},
	"yuna": {"label":"Yuna","gender":"feminine","description":"Equipo técnico y silueta compacta.","box":Rect2(145,250,688,1032),"contacts":[Vector2(430,1226),Vector2(575,1266)]},
	"mara": {"label":"Mara","gender":"feminine","description":"Chaqueta burdeos y prendas de trabajo.","box":Rect2(110,250,688,1032),"contacts":[Vector2(412,1265),Vector2(604,1251)]},
	"lyra": {"label":"Lyra","gender":"feminine","description":"Abrigo verde petróleo y líneas largas.","box":Rect2(110,250,688,1032),"contacts":[Vector2(318,1266),Vector2(560,1239)]},
	"zuri": {"label":"Zuri","gender":"feminine","description":"Chaqueta urbana y acento mostaza.","box":Rect2(110,250,688,1032),"contacts":[Vector2(312,1262),Vector2(580,1231)]},
}


static func ids(gender: String) -> Array:
	return IDS.get("feminine" if gender == "feminine" else "masculine", []).duplicate()


static func resolve(id: String, gender := "masculine") -> String:
	# Old lives do not need a migration, and their old recolor sprites are retired.
	if DESIGNS.has(id): return id
	return "yuna" if gender == "feminine" else "ren"


static func definition(id: String, gender := "masculine") -> Dictionary:
	return Dictionary(DESIGNS[resolve(id,gender)]).duplicate(true)


static func body(id: String, gender := "masculine") -> Texture2D:
	return VisualAssetRegistry.load_art("protagonist",resolve(id,gender))


static func portrait(id: String, gender := "masculine", bust := false) -> Texture2D:
	var source := body(id,gender)
	if source == null: return null
	var framed := AtlasTexture.new()
	framed.atlas = source
	framed.region = Rect2(140,0,780,700) if bust else Rect2(260,0,480,440)
	return framed


static func choices(gender: String) -> Array:
	var result := []
	for id: String in ids(gender):
		var row := definition(id)
		row["id"] = id
		row["portrait"] = portrait(id)
		result.append(row)
	return result
