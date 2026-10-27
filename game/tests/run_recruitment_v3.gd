extends SceneTree

var failures := 0
var assertions := 0
var base := "user://recruitment_v3_" + LifeState.create_id()

class FakeSaves:
	extends RefCounted
	var fail := false
	func save_life(life: LifeState, _revision: int) -> Dictionary:
		if fail: return {"ok": false}
		life.revision += 1
		return {"ok": true}

func _initialize() -> void: call_deferred("_run")

func check(value: bool, title: String) -> void:
	assertions+=1
	if not value: failures+=1; print("FAIL "+title)

func _run() -> void:
	var data := LivingCityData.new()
	check(data.load_all(),"catalogs valid")
	var account := LocalAccountProvider.new("audit",base)
	var service := RecruitmentService.new(data,account,null,891)
	account.grant_cipher(100000,"test-funds")
	check(service.weapons.size()==13,"13 weapons")
	var first := service.pull("banner_corporate",10,"op-a")
	var balance := account.cipher_balance()
	var retry := service.pull("banner_corporate",10,"op-a")
	check(CanonicalJson.stringify(first.pulls)==CanonicalJson.stringify(retry.pulls),"idempotent results")
	check(account.cipher_balance()==balance,"no double charge")
	var life := LifeState.create_new(42)
	var saves := FakeSaves.new()
	saves.fail=true
	var initial := life.player.inventory.size()
	check(not service.deliver_pending(life,saves).ok,"delivery failure")
	check(life.player.inventory.size()==initial,"inventory rollback")
	check(not service.state().entitlements.is_empty(),"pending retained")
	saves.fail=false
	check(service.deliver_pending(life,saves).ok,"delivery success")
	var inventory_size := life.player.inventory.size()
	var credits := int(life.economy.credits)
	check(service.deliver_pending(life,saves).ok,"delivery retry")
	check(life.player.inventory.size()==inventory_size and int(life.economy.credits)==credits,"no duplicate life rewards")
	account.fail_next_save=true
	var failed := service.pull("banner_corporate",1,"save-failed")
	check(not failed.ok,"account failure")
	check(account.cipher_balance()==balance,"account charge rollback")
	var retry_failed := service.pull("banner_corporate",1,"save-failed")
	check(retry_failed.ok,"same operation retry")
	for banner in ["banner_corporate","banner_underground","banner_independent","banner_faction"]:
		account.update_fields({"pity":49,"four_pity":9,"beginner_count":55,"guaranteed_target":false})
		var forced := service.pull(banner,1)
		check(forced.pulls[0].get("target",false),"hard50 featured "+banner)
		check(service.state().pity==0 and service.state().four_pity==0,"shared reset only featured")
	account.update_fields({"pity":18,"four_pity":8,"guaranteed_target":true})
	check(service.select_banner("banner_faction"),"select banner")
	check(service.state().pity==18 and service.state().four_pity==8 and service.state().guaranteed_target,"banner preserves guarantees")
	for count in [9,29,49]:
		account.update_fields({"pity":0,"four_pity":0,"beginner_count":count,"guaranteed_target":false})
		var beginner := service.pull("banner_independent",1)
		check(beginner.pulls[0].type=="character" and int(beginner.pulls[0].rarity)>=(4 if count==9 else 5),"beginner "+str(count+1))
		if count==49: check(beginner.pulls[0].target,"beginner50 featured")
	var rng_save := str(service.state().rng_state)
	var reopened := RecruitmentService.new(data,LocalAccountProvider.new("audit",base),null,1)
	check(str(reopened._rng.state)==rng_save,"random stream restored")
	for count in [0,9,39,49]:
		account.update_fields({"pity":count,"four_pity":9,"beginner_count":55})
		var rates := service.next_rates()
		var sum := 0.0
		for value in rates.values(): sum+=float(value)
		check(absf(sum-1.0)<0.000001,"next rates sum100")
		check(rates.credits==0.0 and rates.weapon3==0.0 and rates.character3==0.0,"ten guarantee suppresses commons")
	var counters := {"pity":0,"four_pity":0,"beginner_count":51,"guaranteed_target":false}
	var non_featured := false
	for i in range(10000):
		var previous_pity := int(counters.pity)
		var prize := service._draw_reward("banner_faction",counters,false)
		if prize.type=="character" and prize.rarity==5 and not prize.target:
			non_featured=true
			check(int(counters.pity)==previous_pity+1 and counters.guaranteed_target,"non featured5 does not reset")
		check(int(counters.four_pity)<10,"ten consecutive singles upper bound")
		check(int(counters.pity)<50,"featured guarantee upper bound")
	check(non_featured,"seed exercises lost55")
	var dupe := {"type":"character","character_id":"crew_iris_vale","definition_id":"crew_iris_vale","rarity":5}
	for copy_index in range(7):
		account.commit_recruitment("duplicate-"+str(copy_index),100,[dupe.duplicate()],0,false,60)
	check(int(account.recruitment_state().roster.crew_iris_vale.neural_link)==5,"Neural Link cap5")
	check(int(account.recruitment_state().black_credits)>=20,"overflow BlackCredits")
	var durable := SaveCoordinator.new("rewards",base)
	var durable_life := LifeState.create_new(63)
	check(durable.create_life(durable_life).ok,"durable life created")
	account.commit_recruitment("pending-proof",100,[{"type":"weapon","definition_id":"w_kestrel_p9","rarity":3,"quantity":1,"reward_id":"pending-proof:0","life_id":durable_life.life_id}],0,false,60)
	durable.inject_failure_once("before_temporary_write")
	check(not service.deliver_pending(durable_life,durable).ok,"real life save failure")
	account.fail_next_save=true
	check(not service.deliver_pending(durable_life,durable).ok,"ack failure keeps receipt")
	var loaded := durable.load_life(durable_life.life_id)
	check(loaded.get("ok",false),"durable life reload")
	if not loaded.get("ok",false):
		print("LOAD_ERROR "+JSON.stringify(loaded))
		quit(1)
		return
	var restored: LifeState = loaded.life
	var prior_size := restored.player.inventory.size()
	check(service.deliver_pending(restored,durable).ok,"restart reconciles pending")
	check(restored.player.inventory.size()==prior_size,"restart receipt blocks duplicate weapon")
	var path := base+"/migration/account/account_cache.json"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	var file := FileAccess.open(path,FileAccess.WRITE)
	file.store_string(JSON.stringify({"schema_version":2,"profile_id":"profile_migration","cipher":777,"roster":{"crew_iris_vale":{"copies":2,"neural_link":1}},"history":[{"operation_id":"old","cost":100,"timestamp":2,"pulls":[{"character_id":"crew_iris_vale","rarity":5}]}],"resolved_operations":["old"]}))
	file.close()
	var migrated := LocalAccountProvider.new("migration",base)
	check(migrated.cipher_balance()==777 and migrated.recruitment_state().roster.has("crew_iris_vale"),"migration retains account")
	check(migrated.recruitment_state().history.size()==1 and migrated.snapshot().schema_version==3,"migration retains history")
	check(migrated.recruitment_state().four_pity==0,"migration initializes new fields")
	var recovered_before := account.snapshot()
	var account_path := account._account_path()
	var temp_path := account_path.trim_suffix(".json")+".tmp.json"
	DirAccess.copy_absolute(ProjectSettings.globalize_path(account_path),ProjectSettings.globalize_path(temp_path))
	DirAccess.rename_absolute(ProjectSettings.globalize_path(account_path),ProjectSettings.globalize_path(account_path.trim_suffix(".json")+".interrupted.json"))
	var recovered := LocalAccountProvider.new("audit",base)
	check(CanonicalJson.stringify(recovered.snapshot())==CanonicalJson.stringify(recovered_before),"account recovers verified temp after interrupted rotation")
	for id in ["iris_vale","rook_ash","kael_orbit","vesper_kade"]:
		var image := (load("res://assets/recruitment/v3/"+id+"_figure.png") as Texture2D).get_image()
		check(image!=null and image.detect_alpha()!=Image.ALPHA_NONE,"real transparent figure "+id)
		var background := (load("res://assets/recruitment/v3/"+id+"_background.png") as Texture2D).get_image()
		check(background!=null and background.get_width()>background.get_height(),"panoramic background "+id)
	var currency := CipherEconomyService.new(account)
	var old_sources: Dictionary = account.recruitment_state().cipher_sources
	life.missions={"states":{"m_news_01":{"status":"completed"}}}
	life.player.level=10
	life.metadata["trial_wins"]={"crew_iris_vale":true}
	balance=account.cipher_balance()
	check(currency.reconcile(life),"currency reconcile")
	check(account.cipher_balance()==balance+550,"mission100 level400 trial50")
	check(currency.reconcile(life) and account.cipher_balance()==balance+550,"currency once")
	balance=account.cipher_balance()
	check(currency.record_activity("travel","2099-05-24"),"daily first")
	check(account.cipher_balance()==balance,"two distinct categories required")
	check(currency.record_activity("travel","2099-05-24") and account.cipher_balance()==balance,"same category no reward")
	check(currency.record_activity("purchase","2099-05-24"),"daily second")
	check(account.cipher_balance()==balance+100,"daily paid")
	currency.record_activity("combat","2099-05-23")
	check(account.cipher_balance()==balance+100,"clock reversal no extra")
	currency.record_activity("combat","2099-05-25")
	check(account.cipher_balance()==balance+100,"new day needs two")
	currency.record_activity("purchase","2099-05-25")
	check(account.cipher_balance()==balance+200,"new day paid")
	print("SIMULATING BASE 1000000")
	var audit := service.audit_distribution(1000000,2099,false)
	for key: String in RecruitmentService.BASE:
		var rate := float(audit.categories[key])/1000000.0
		check(absf(rate-float(RecruitmentService.BASE[key]))<0.002,"base rate "+key)
	print("BASE "+JSON.stringify(audit.categories))
	print("SIMULATING EFFECTIVE 1000000")
	var effective := service.audit_distribution(1000000,2099,true)
	check(effective.max_pity==50,"hard50 upper bound")
	check(float(effective.rates[5])>0.015,"effective soft pity")
	print("EFFECTIVE "+JSON.stringify(effective.categories))
	for character: Dictionary in data.all("characters"):
		var defense_trial := RecruitmentTrial.new(character)
		check(defense_trial.command("training_block").get("ok",false),"block starts "+str(character.name))
		defense_trial.advance(1.0/60.0)
		check(defense_trial.simulator.actor("trial_player").state==CombatActorState.STATE_BLOCK,"block applies "+str(character.name))
		for tick in range(140): defense_trial.advance(1.0/60.0)
		check(defense_trial.simulator.actor("trial_player").state!=CombatActorState.STATE_BLOCK,"block releases "+str(character.name))
		var trial := RecruitmentTrial.new(character)
		var hp := life.player.to_dict()
		for tick in range(5000):
			if tick%45==0: trial.command("trial_attack_2" if tick%480==0 else "trial_attack_0")
			trial.advance(1.0/60.0)
			if trial.simulator.resolved: break
		check(trial.simulator.resolved,"trial completes "+str(character.name))
		check(trial.simulator.outcome=="victory","trial can be won "+str(character.name))
		check(CanonicalJson.stringify(hp)==CanonicalJson.stringify(life.player.to_dict()),"trial isolated")
	print("RECRUITMENT_V3 assertions=%d failures=%d" % [assertions,failures])
	quit(failures)
