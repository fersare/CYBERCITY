class_name SocialService
extends RefCounted

const MAX_POSTS: int = 120
const Presence = preload("res://living_city/social_presence.gd")

var _templates: Array = SocialCatalog.templates()
var _events: EventHub


func _init(events: EventHub = null) -> void:
	_events = events


func counts() -> Dictionary:
	return {"accounts": SocialCatalog.accounts().size(), "templates": _templates.size()}


func initialize(life: LifeState) -> void:
	if not life.social is Dictionary:
		life.social = {}
	if not life.social.has("posts") or not life.social.get("posts", []) is Array:
		life.social["posts"] = []
	if not life.social.has("contacts") or not life.social.get("contacts", {}) is Dictionary:
		life.social["contacts"] = {}
	if not life.social.has("responses") or not life.social.get("responses", []) is Array:
		life.social["responses"] = []
	for field: String in ["following","likes","saved_posts","post_replies"]:
		if not life.social.has(field) or not life.social.get(field,{}) is Dictionary: life.social[field]={}
	Presence.initialize(life)


func react(life: LifeState, event_name: StringName, payload: Dictionary, now_minutes: int) -> Dictionary:
	if str(payload.get("visibility","public"))=="private":
		return {"ok":true,"code":"private"}
	initialize(life)
	var event_kind: String = _event_kind(event_name)
	if event_kind.is_empty():
		return {"ok": true, "code": "ignored"}
	var event_ref: String=str(payload.get("news_id",payload.get("mission_id",payload.get("item_id",payload.get("sector_id","city")))))
	var seed_text: String = "%s:%s:%d" % [event_name,event_ref,now_minutes]
	var selected: Dictionary = _templates[_stable_index(seed_text, _templates.size())]
	if str(selected.get("event_kind", "")) != event_kind:
		for offset: int in range(_templates.size()):
			var candidate: Dictionary = _templates[(_stable_index(seed_text, _templates.size()) + offset) % _templates.size()]
			if str(candidate.get("event_kind", "")) == event_kind:
				selected = candidate
				break
	var dedupe_key: String = "%s:%s:%d" % [event_name,event_ref,now_minutes / 60]
	for value: Variant in life.social["posts"]:
		if str(Dictionary(value).get("dedupe_key", "")) == dedupe_key:
			return {"ok": true, "code": "deduplicated"}
	var post: Dictionary = {
		"post_id": LifeState.create_id(), "account_id": selected.get("account_id", ""),
		"text": selected.get("text", ""), "event_name": str(event_name), "created_at": now_minutes,
		"deep_link": _deep_link(event_name, payload), "dedupe_key": dedupe_key,
	}
	if event_kind=="news":
		var article := NewsService.new(MissionService.new(),NotificationService.new()).article(str(payload.get("news_id","")))
		if not article.is_empty(): post["text"]="«%s»\n%s" % [str(article.text.es.title),str(selected.get("text",""))]
	if event_kind=="weather":
		var weather := str(payload.get("to",payload.get("weather",payload.get("state",""))))
		var sector := str(payload.get("sector_id",""))
		var weather_label: String={"clear":"Despejado","rain":"Lluvia","fog":"Niebla","storm":"Tormenta","blackout":"Apagón"}.get(weather,"Cambio de condiciones")
		if not weather.is_empty(): post["text"]="%s en %s. %s" % [weather_label,str(NewsCatalog.SECTOR_NAMES.get(sector,"el sector")),str(selected.get("text",""))]
	if event_kind=="mission":
		var definition := MissionService.new().definition(str(payload.get("mission_id","")))
		if not definition.is_empty():
			var title: String=str(definition.title)
			var status: String=str(payload.get("status",""))
			if status=="completed":
				post["text"]="La investigación «%s» ha terminado. %s No difundimos datos personales de los implicados." % [title,"El resultado fue entregado por un canal público." if str(payload.get("outcome_id",""))=="public" else "El informe permanece reservado."]
			elif status=="failed": post["text"]="La investigación «%s» fue retirada. El caso no está resuelto; una retirada no demuestra que la denuncia fuera falsa." % title
			elif status in ["active","partial"]: post["text"]="La investigación «%s» sigue abierta. No hay un resultado definitivo: una pista no equivale a una condena." % title
			else: post["text"]="Hay una pista disponible sobre «%s». El caso necesita contrastarse antes de sacar conclusiones." % title
	life.social["posts"].push_front(post)
	# Event retention cannot evict the player's authored timeline.
	var npc_count := 0
	for i in range(life.social.posts.size()):
		if str(life.social.posts[i].get("account_id",""))!="protagonist": npc_count+=1
	for i in range(life.social.posts.size()-1,-1,-1):
		if npc_count<=MAX_POSTS: break
		if str(life.social.posts[i].get("account_id",""))!="protagonist": life.social.posts.remove_at(i); npc_count-=1
	if _events != null:
		_events.publish("social_post_created", {"post_id": post["post_id"], "account_id": post["account_id"]})
	return {"ok": true, "code": "posted", "post": post}


func posts(life: LifeState) -> Array:
	initialize(life)
	var result := Array(life.social["posts"]).duplicate(true)
	# Adapt only obsolete generated NPC copy, never a player's authored text.
	# IDs, links, timestamps, reactions and the saved source remain untouched.
	for post: Dictionary in result:
		if str(post.get("account_id",""))=="protagonist": continue
		var old_text := str(post.get("text",""))
		var obsolete := false
		for prefix: String in ["Comunicado de red:","La calle ya lo sabe:","Nuestra gente informa:","Frecuencia abierta:"]:
			if old_text.begins_with(prefix): obsolete=true; break
		if not obsolete: continue
		var kind := _event_kind(StringName(str(post.get("event_name",""))))
		for template: Dictionary in _templates:
			if str(template.account_id)==str(post.get("account_id","")) and str(template.event_kind)==kind:
				post["text"]=str(template.text)
				break
		var link := str(post.get("deep_link",""))
		if kind=="news" and link.begins_with("nexus://internet/article?id="):
			var article := NewsService.new(MissionService.new(),NotificationService.new()).article(link.trim_prefix("nexus://internet/article?id="))
			if not article.is_empty(): post["text"]="«%s»\n%s" % [str(article.text.es.title),str(post.text)]
	# Editorial welcome content is not an event broadcast or a player's publication.
	# Only reactions/replies to these stable IDs are stored in the life.
	for post: Dictionary in SocialCatalog.seed_posts(): result.append(post)
	return result

# InternetService invokes this on its private candidate and commits before feedback.
func interact(life: LifeState, action: String, id: String, argument: String) -> Dictionary:
	initialize(life)
	if action=="social_publish": return Presence.publish(life,argument,id)
	if action in ["social_follow","social_like","social_save"] and argument not in ["on","off"]: return {"ok":false,"code":"unknown_response"}
	if action=="social_follow":
		if SocialCatalog.profile(id).is_empty(): return {"ok":false,"code":"unknown_contact"}
		life.social.following[id]=argument=="on"
		return {"ok":true,"message":"Cuenta seguida." if argument=="on" else "Dejaste de seguir esta cuenta."}
	var exists := false
	for post: Dictionary in posts(life):
		if str(post.get("post_id",""))==id: exists=true; break
	if not exists: return {"ok":false,"code":"post_not_available"}
	if action=="social_comment": return Presence.comment(life,id,argument)
	if action in ["social_like","social_save"]:
		var key := "likes" if action=="social_like" else "saved_posts"
		life.social[key][id]=argument=="on"
		return {"ok":true,"message":("Reacción guardada." if action=="social_like" else "Publicación guardada.") if argument=="on" else "Se retiró tu reacción." if action=="social_like" else "Publicación retirada de guardados."}
	if action=="social_reply":
		var replies := {"ack":"Gracias por compartirlo. Lo tendré en cuenta.","context":"Me interesa conocer el contexto antes de sacar conclusiones.","source":"Si hay un documento o una fuente pública, prefiero contrastarlo allí."}
		if not replies.has(argument): return {"ok":false,"code":"unknown_response"}
		var rows: Array=life.social.post_replies.get(id,[]).duplicate(true)
		for row: Dictionary in rows:
			if str(row.get("choice",""))==argument: return {"ok":false,"code":"decision_recorded"}
		rows.append({"choice":argument,"text":replies[argument],"created_at":life.total_minutes,"author":"protagonist"})
		life.social.post_replies[id]=rows
		return {"ok":true,"message":"Respuesta publicada. No incluye datos de tu vivienda ni tus compras."}
	return {"ok":false,"code":"unknown_action"}


func add_contact(life: LifeState, account_id: String) -> Dictionary:
	initialize(life)
	var known: bool = false
	for account_value: Variant in SocialCatalog.accounts():
		if str(Dictionary(account_value).get("account_id", "")) == account_id:
			known = true
	if not known:
		return {"ok": false, "code": "unknown_contact"}
	var contacts: Dictionary = Dictionary(life.social["contacts"])
	var contact: Dictionary=Dictionary(contacts.get(account_id,{})).duplicate(true)
	contact["status"]="connected"
	if not contact.has("intel"): contact["intel"]=0
	contacts[account_id]=contact
	life.social["contacts"] = contacts
	return {"ok": true, "code": "contact_added"}


func _event_kind(event_name: StringName) -> String:
	var value: String = str(event_name)
	if value.begins_with("news_"): return "news"
	if value.begins_with("mission_"): return "mission"
	if value == "weather_changed": return "weather"
	if value in ["market_purchase", "property_purchased", "vehicle_purchased"]: return "purchase"
	if value == "world_director_event": return "world"
	return ""


func _deep_link(event_name: StringName, payload: Dictionary) -> String:
	if str(event_name).begins_with("news_"):
		return "nexus://internet/article?id=" + str(payload.get("news_id", ""))
	if str(event_name).begins_with("mission_"):
		return "nexus://operations/mission?id=" + str(payload.get("mission_id", ""))
	if str(event_name) == "weather_changed":
		return "nexus://city/map?sector=" + str(payload.get("sector_id", ""))
	return "nexus://internet/ghostline"


func _stable_index(value: String, modulus: int) -> int:
	var hash_value: int = 2166136261
	for byte: int in value.to_utf8_buffer():
		hash_value = (hash_value ^ byte) * 16777619
	return posmod(hash_value, maxi(modulus, 1))
