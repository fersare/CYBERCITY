extends SceneTree

var checks := 0
var failures := 0
var event_count := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	checks+=1
	if not ok: failures+=1; printerr("FAIL "+message)

func _run() -> void:
	var data := LivingCityData.new(); var player_data := PlayerDataManager.new()
	check(data.load_all(),"living data"); check(player_data.load_all(),"player data")
	var saves := SaveCoordinator.new("internet_test","user://internet_test")
	var clock := WorldClock.new(); var events := EventHub.new()
	events.event_published.connect(func(_event: StringName,_payload: Dictionary): event_count+=1)
	var travel := TravelService.new(player_data,EconomyService.new(),null,clock,saves,events,RandomService.new(2099))
	var internet := InternetService.new(data,player_data,saves,events,clock,travel)
	check(HousingCatalog.CASES.size()==6,"six authored housing contexts")
	var index := 0
	for id: String in HousingCatalog.CASES:
		var life := LifeState.create_new(2099+index); life.economy["credits"]=500000
		WorldDirectorService.new(data).initialize(life)
		SocialService.new().initialize(life)
		NewsService.new(MissionService.new(),NotificationService.new()).initialize(life,life.total_minutes)
		MarketService.new(data,player_data,InventoryService.new(player_data),EconomyService.new(),null).initialize(life)
		check(saves.create_life(life).get("ok",false),id+" saved fixture")
		var row := internet.housing(life,id)
		life.player.world.travel["current_location"]="loc_corporate_plaza" if str(row.location_id)!="loc_corporate_plaza" else "loc_neon_market"
		check(saves.save_life(life,life.revision).get("ok",false),"remote fixture")
		var before := CanonicalJson.checksum(life.to_dict())
		check(internet.execute(life,"visit",id).get("code","")=="wrong_location",id+" remote inspection rejected")
		check(CanonicalJson.checksum(life.to_dict())==before,"rejection is read only")
		check(internet.execute(life,"rest",id).get("code","")=="wrong_location","remote rest rejected")
		check(internet.execute(life,"buy_home",id,"community").get("code","")=="contact_and_visit_required","cooperative agreement gated")
		check(internet.execute(life,"publish",id).get("code","")=="visit_required","unknown information cannot be public")
		check(internet.execute(life,"registry",id).get("ok",false),id+" registry")
		check(internet.execute(life,"contact",id).get("ok",false),id+" contact")
		check(internet.execute(life,"locate",id).get("ok",false),id+" real map destination")
		check(travel.discovered(life).has(str(row.location_id)),"listing can locate a public address")
		life.player.world.travel["current_location"]=str(row.location_id); life.total_minutes=12*60; clock.reset(life.total_minutes)
		check(saves.save_life(life,life.revision).get("ok",false),"arrival fixture")
		var initial_player := life.player
		check(internet.execute(life,"visit",id).get("ok",false),id+" onsite visit")
		check(life.total_minutes==730,"inspection takes ten minutes")
		var price := int(row.price)*9/10 if index%2==0 else int(row.price)
		var old_credits := int(life.economy.credits)
		var operation_id := LifeState.create_id()
		var agreement := "community" if index%2==0 else "private"
		var result := internet.execute(life,"buy_home",id,agreement,operation_id)
		check(result.get("ok",false),id+" purchase "+str(result))
		check(life.properties.has(id) and int(life.economy.credits)==old_credits-price,"price and ownership atomic")
		check(internet.execute(life,"buy_home",id,agreement,operation_id).get("code","")=="already_completed","retry does not buy twice")
		check(internet.execute(life,"buy_home",id,"different",operation_id).get("code","")=="operation_conflict","same identifier different payload rejected")
		check(internet.housing(life,id).capacity==(int(row.storage_capacity)*4/5 if index%2==0 else int(row.storage_capacity)),"storage agreement applies")
		check(internet.execute(life,"primary",id).get("ok",false),"primary residence")
		check(travel.current_location(life)==str(row.location_id),"primary does not teleport")
		life.player.neural.stress=45; life.reputation["heat"]=10
		check(saves.save_life(life,life.revision).get("ok",false),"stress fixture")
		check(internet.execute(life,"rest",id).get("ok",false),"rest")
		check(life.total_minutes==790 and life.player.neural.stress==25,"rest advances clock and reduces real stress")
		check(life.player==initial_player and clock.total_minutes==790,"player and clock references retained")
		check(int(life.reputation.heat)==(8 if id=="prop_safehouse" else 10),"safehouse heat decay only")
		var inventory := InventoryService.new(player_data)
		var added := inventory.add_item(life.player,"mat_mechanical",2)
		check(added.get("ok",false),"material fixture")
		var instance := str(added.instance_id)
		var copy: Dictionary=life.player.inventory.back().duplicate(true)
		check(saves.save_life(life,life.revision).get("ok",false),"inventory saved")
		check(internet.execute(life,"deposit",id,instance).get("ok",false),"deposit")
		check(internet.housing(life,id).state.storage[0]==copy,"identity quantity and condition kept")
		check(internet.execute(life,"withdraw",id,instance).get("ok",false),"withdraw")
		check(life.player.inventory.back()==copy,"round trip same instance")
		before=CanonicalJson.checksum(life.to_dict())
		check(not internet.execute(life,"withdraw",id,instance).get("ok",false),"duplicate withdraw rejected")
		check(CanonicalJson.checksum(life.to_dict())==before,"duplicate cannot alter inventory")
		var posts_before := Array(life.social.posts).size()
		check(posts_before==0,"private housing interactions not broadcast")
		check(internet.execute(life,"job",id,"repair").get("ok",false),"specific local repair")
		check(int(life.player.inventory.back().quantity)==1 and life.total_minutes==835,"repair consumes component and time")
		var vendor := str(HousingCatalog.VENDORS[id])
		var discounted := MarketService.new(data,player_data,inventory,EconomyService.new(),null).catalog(life,vendor)
		check(discounted[0].get("neighborhood_discount",0)==5,"repair endorsement affects actual prices")
		check(HousingCatalog.vendor_discount(life,vendor)==0.05,"best favor does not stack")
		var available_offer: Dictionary={}
		for offer: Dictionary in discounted:
			if int(offer.get("stock",0))>0: available_offer=offer; break
		check(not available_offer.is_empty(),"discounted in-stock fixture")
		var before_discounted_purchase := int(life.economy.credits)
		var discounted_result := internet.execute(life,"buy_item",vendor,str(available_offer.get("item_id","")))
		check(discounted_result.get("ok",false),"discounted vendor purchase "+id+" "+str(discounted_result))
		check(int(life.economy.credits)==before_discounted_purchase-int(available_offer.get("price",0)),"advertised discounted price equals charged price")
		check(internet.execute(life,"job",id,"report").get("code","")=="job_already_done","day cooldown across approaches")
		check(internet.execute(life,"publish",id).get("ok",false),"voluntary verified publication")
		check(Array(life.social.posts).size()==1,"only explicit publication appears")
		check(internet.execute(life,"publish",id).get("code","")=="already_shared","no repeated publication")
		check(SocialService.new().react(life,&"property_purchased",{"visibility":"private"},life.total_minutes).code=="private","social privacy guard")
		var favorite := "nexus://internet/property?id="+id
		check(internet.execute(life,"favorite",favorite).get("ok",false),"favorite saved")
		var loaded := saves.load_life(life.life_id)
		check(loaded.get("ok",false),"reload")
		if loaded.get("ok",false): check(CanonicalJson.checksum(loaded.life.to_dict())==CanonicalJson.checksum(life.to_dict()),"full round trip")
		if loaded.get("ok",false): check(HousingCatalog.vendor_discount(loaded.life,vendor)==0.05,"endorsement restored")
		var snap := internet.snapshot(life)
		check(snap.properties.size()==6 and snap.vehicles.size()==8 and snap.vendors.size()==6,"complete actual catalogs")
		check(snap.properties[0].image!=null and snap.vehicles[0].front!=null,"existing individual art imported")
		life.total_minutes+=1440; clock.reset(life.total_minutes); saves.save_life(life,life.revision)
		check(internet.execute(life,"job",id,"report").get("code","")=="job_already_done","resolved job remains resolved next day")
		check(internet.execute(life,"favorite",favorite).get("ok",false),"favorite toggled off")
		check(Array(internet.memory(life).favorites).is_empty(),"favorite removed")
		index+=1
	# Persistence failure: revision conflict leaves all live state and events intact.
	var life := LifeState.create_new(2999); life.economy["credits"]=30000
	check(saves.create_life(life).get("ok",false),"rollback fixture")
	var stale := LifeState.from_dict(life.to_dict(),life.life_id,life.revision)
	check(saves.save_life(stale,stale.revision).get("ok",false),"advance disk revision")
	var original := CanonicalJson.checksum(life.to_dict()); var event_before := event_count
	var op := LifeState.create_id()
	check(internet.execute(life,"buy_home","prop_cheap_room","private",op).get("code","")=="save_failed","save failure surfaced")
	check(CanonicalJson.checksum(life.to_dict())==original and event_before==event_count,"no premature mutation or event")
	life.revision=stale.revision
	check(internet.execute(life,"buy_home","prop_cheap_room","private",op).get("ok",false),"same operation retries after conflict")
	check(internet.execute(life,"buy_vehicle","veh_kestrel_s1").get("ok",false),"vehicle delivered")
	check(travel.has_owned_vehicle(life) and travel.owned_vehicle_id(life)=="veh_kestrel_s1","personal transport enabled")
	check(internet.execute(life,"buy_home","prop_penthouse","private").get("code","")=="insufficient_credits","insufficient funds")
	MarketService.new(data,player_data,InventoryService.new(player_data),EconomyService.new(),null).initialize(life)
	life.economy["credits"]=1000
	saves.save_life(life,life.revision)
	var catalog := MarketService.new(data,player_data,InventoryService.new(player_data),EconomyService.new(),null).catalog(life,"vendor_neon_market")
	var stock := int(catalog[0].stock)
	check(internet.execute(life,"buy_item","vendor_neon_market","street_knife").get("ok",false),"exchange item delivered")
	check(int(life.markets.stock["vendor_neon_market:street_knife"])==stock-1,"stock decremented")
	check(internet.execute(life,"buy_item","vendor_darknet","w_oathkeeper").get("code","")=="access_locked","darknet not leaked")
	check(not internet.execute(life,"read","news_mission_missing_courier").get("ok",false),"unpublished news cannot unlock mission")
	var uninitialized := LifeState.create_new(9011)
	var pure := CanonicalJson.checksum(uninitialized.to_dict())
	internet.snapshot(uninitialized)
	check(CanonicalJson.checksum(uninitialized.to_dict())==pure,"snapshot cannot initialize or mutate live state")
	# Capacity, equipment and opening hours remain authoritative in the service.
	life.player.world.travel["current_location"]="loc_neon_market"
	life.total_minutes=720; clock.reset(720)
	var web := internet.memory(life)
	var home: Dictionary=web.homes["prop_cheap_room"]
	home["storage"]=[]
	for i in range(20): home.storage.append({"instance_id":"full_"+str(i),"definition_id":"mat_mechanical","quantity":1,"condition":"good"})
	web.homes["prop_cheap_room"]=home; life.metadata["internet_v3"]=web
	saves.save_life(life,life.revision)
	var knife := str(life.player.inventory[0].instance_id)
	check(internet.execute(life,"deposit","prop_cheap_room",knife).get("code","")=="storage_full","full capacity cannot be exceeded")
	home["storage"]=[]; web.homes["prop_cheap_room"]=home; life.metadata["internet_v3"]=web
	life.player.loadout["primary_weapon"]=life.player.inventory[0].duplicate(true)
	saves.save_life(life,life.revision)
	check(internet.execute(life,"deposit","prop_cheap_room",knife).get("code","")=="item_equipped","even malformed shared equipment cannot be stored")
	life.player.loadout.clear()
	life.player.world.travel["current_location"]="loc_corporate_plaza"; life.total_minutes=0; clock.reset(0)
	saves.save_life(life,life.revision)
	var opens := int(Dictionary(player_data.location("loc_corporate_plaza").get("hours",{})).get("open",0))
	if opens>0: check(internet.execute(life,"visit","prop_secure_condo").get("code","")=="location_closed","public inspection respects opening hours")
	else: check(travel.is_open("loc_corporate_plaza",0),"actual 24h access honored")
	var closes := int(Dictionary(player_data.location("loc_corporate_plaza").get("hours",{})).get("close",24))
	life.total_minutes=closes*60-5; clock.reset(life.total_minutes); saves.save_life(life,life.revision)
	if closes<24 and closes>opens: check(internet.execute(life,"visit","prop_secure_condo").get("code","")=="closing_soon","inspection must fit closing time")
	life.player.world.travel["current_location"]="loc_corporate_plaza"; life.total_minutes=0; clock.reset(0)
	life.player.neural.stress=45
	check(travel.discover(life,"loc_neon_market").get("ok",false),"known home address")
	saves.save_life(life,life.revision)
	check(travel.can_access(life,"loc_neon_market",30),"owned residence accessible at night")
	var rng := RandomNumberGenerator.new(); rng.seed=2099
	var night_trip := travel.travel(life,"loc_neon_market","vehicle",rng,LifeState.create_id(),"none")
	check(night_trip.get("ok",false),"real night trip reaches owned residence "+str(night_trip))
	check(travel.current_location(life)=="loc_neon_market","night arrival stored")
	check(not travel.is_open("loc_neon_market",life.total_minutes),"residential access does not open the commerce")
	check(internet.execute(life,"rest","prop_cheap_room").get("ok",false),"owner can rest while market closed")
	check(life.player.neural.stress==25,"night rest applies real stress reduction")
	# Expiration is checked even before a normal tick removes the article.
	var news := NewsService.new(MissionService.new(),NotificationService.new())
	news.initialize(life,life.total_minutes)
	var normal_id := ""
	for article: Dictionary in news.active_articles(life):
		if str(article.kind)=="normal": normal_id=str(article.news_id); break
	check(not normal_id.is_empty(),"ordinary article fixture")
	if not normal_id.is_empty():
		life.total_minutes=int(life.news.published[normal_id].expires_at)
		clock.reset(life.total_minutes); saves.save_life(life,life.revision)
		check(internet.execute(life,"read",normal_id).get("code","")=="news_not_published","expiration exact boundary")
		check(internet.snapshot(life).articles.filter(func(row): return str(row.id)==normal_id).is_empty(),"expired article absent from search snapshot")
	check(news.publish_story(life,"news_mission_missing_courier",life.total_minutes).get("ok",false),"mission publication fixture")
	saves.save_life(life,life.revision)
	check(internet.execute(life,"read","news_mission_missing_courier").get("ok",false),"published article read transaction")
	check(not MissionService.new().state_for(life,"mission_missing_courier").is_empty(),"published article unlocks authored mission")
	check(Array(life.notifications).any(func(row): return str(row.deep_link)=="nexus://operations/mission?id=mission_missing_courier"),"mission alert saved with deep link")
	print("INTERNET SERVICE: %d checks, %d failures" % [checks,failures])
	quit(1 if failures>0 else 0)
