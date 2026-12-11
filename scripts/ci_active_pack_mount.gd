extends SceneTree
## Run against the compact installer, not the source tree.
var failures:Array[String]=[]
func _initialize()->void:call_deferred("run")
func check(ok:bool,why:String)->void:
	if not ok:failures.append(why);printerr("ACTIVE_PACK_FAIL ",why)
func button(node:Node,text:String)->Button:
	for item in node.find_children("*","Button",true,false):
		if item.text==text:return item
	return null
func wait_world(path:String)->Node3D:
	for frame in 360:
		await process_frame
		if current_scene!=null and current_scene.scene_file_path==path and current_scene.quest_controller!=null and current_scene._gameplay_started_once:return current_scene
	check(false,"world did not become ready "+path)
	return null
func _fetch_verified_prior_pack(entry:Dictionary,destination:String)->Dictionary:
	var url:String=str(entry.get("url",""))
	var expected:String=str(entry.get("sha256",""))
	var size:int=int(entry.get("size",0))
	if not url.begins_with("https://github.com/cosmerearchives-creator/Android-DnD-Roguelike/releases/download/v") or expected.length()!=64 or size<=0:
		return {"ok":false,"reason":"invalid published pack manifest"}
	var uri:=url
	var allowed_hops:int=0
	while allowed_hops<8:
		var host:String=uri.get_slice("/",2)
		if not (host=="github.com" or host=="release-assets.githubusercontent.com" or host.ends_with(".githubusercontent.com")):
			return {"ok":false,"reason":"disallowed content host"}
		var client:=HTTPClient.new()
		var err:Error=client.connect_to_host(host,443,TLSOptions.client())
		if err!=OK:return {"ok":false,"reason":"connect"}
		var deadline:int=Time.get_ticks_msec()+60000
		while client.get_status() in [HTTPClient.STATUS_RESOLVING,HTTPClient.STATUS_CONNECTING]:
			if Time.get_ticks_msec()>deadline:return {"ok":false,"reason":"connection timeout"}
			client.poll()
			await process_frame
		if client.get_status()!=HTTPClient.STATUS_CONNECTED:return {"ok":false,"reason":"connection failure"}
		var path:String=uri.substr(uri.find("/",8))
		err=client.request(HTTPClient.METHOD_GET,path,["User-Agent: ForestsOfHell-VerifiedPack"],"")
		if err!=OK:return {"ok":false,"reason":"request"}
		deadline=Time.get_ticks_msec()+120000
		while client.get_status()==HTTPClient.STATUS_REQUESTING:
			if Time.get_ticks_msec()>deadline:return {"ok":false,"reason":"request timeout"}
			client.poll()
			await process_frame
		var status:int=client.get_response_code()
		if status in [301,302,303,307,308]:
			var redirect:String=""
			for header in client.get_response_headers():
				if header.to_lower().begins_with("location:"):redirect=header.substr(9).strip_edges()
			if redirect.is_empty():return {"ok":false,"reason":"missing redirect"}
			uri=redirect
			allowed_hops+=1
			continue
		if status!=200:return {"ok":false,"reason":"HTTP "+str(status)}
		var output:=FileAccess.open(destination,FileAccess.WRITE)
		if output==null:return {"ok":false,"reason":"file creation"}
		var digest:=HashingContext.new()
		if digest.start(HashingContext.HASH_SHA256)!=OK:return {"ok":false,"reason":"hash init"}
		var total:int=0
		deadline=Time.get_ticks_msec()+600000
		while client.get_status()==HTTPClient.STATUS_BODY:
			if Time.get_ticks_msec()>deadline:return {"ok":false,"reason":"download timeout"}
			client.poll()
			var data:PackedByteArray=client.read_response_body_chunk()
			if not data.is_empty():
				output.store_buffer(data)
				digest.update(data)
				total+=data.size()
				if total>size:return {"ok":false,"reason":"size overrun"}
			else:await process_frame
		output.close()
		return {"ok":total==size and digest.finish().hex_encode()==expected,"reason":"download digest mismatch" if total!=size else ""}
	return {"ok":false,"reason":"redirect loop"}
func run()->void:
	var manifest:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://content-manifest.json"))
	check(manifest.get("packs",[]).size()==2,"two active packs only")
	var base:String=OS.get_environment("FOH_PACK_DIST")
	check(not base.is_empty(),"pack folder")
	var cache:String=ProjectSettings.globalize_path("user://assetpacks")
	DirAccess.make_dir_recursive_absolute(cache)
	var receipts=ConfigFile.new()
	for entry in manifest.get("packs",[]):
		var file:String=base.path_join(entry.file)
		if not FileAccess.file_exists(file) and str(entry.get("release",""))!="v"+str(manifest.get("versionName","")):
			# Source-identical environment packs are deliberately reused from a
			# verified prior GitHub release. Download the full original pack for
			# actual compact gameplay verification, never rebuild/recompress it.
			var response:Dictionary=await _fetch_verified_prior_pack(entry,file)
			check(bool(response.get("ok",false)),"download verified reused pack "+entry.file+": "+str(response.get("reason","")))
		check(FileAccess.file_exists(file),"pack file "+entry.file)
		if not FileAccess.file_exists(file):quit(1);return
		check(FileAccess.get_sha256(file)==entry.sha256,"pack digest "+entry.file)
		check(ProjectSettings.load_resource_pack(file,false),"mount "+entry.file)
		var cached:String=cache.path_join(str(entry.sha256)+".pck")
		check(DirAccess.copy_absolute(file,cached)==OK,"stage verified cache")
		receipts.set_value("verified",entry.sha256,{"size":entry.size,"modified":FileAccess.get_modified_time(cached)})
	receipts.save(cache.path_join("verification-cache.cfg"))
	for retired in ["res://assets/female_no_race_base.glb","res://assets/weapons/dagger_1.glb","res://assets/goblin_warrior.glb"]:
		check(not ResourceLoader.exists(retired),"retired resource absent "+retired)
	var sources={"unknown_tiefling_paladin_source":28,"unknown_aasimar_source":28,"unknown_sea_elf_male_archer_source":28,"unknown_gnome_grip":58,"unknown_shifter_source":28,"unknown_sea_elf_source":28}
	for id in sources:
		var packed:PackedScene=load("res://assets/origin_preview_local/"+id+".glb")
		check(packed!=null,"origin resource "+id)
		if packed==null:quit(1);return
		var model:Node3D=packed.instantiate()
		var rig:Skeleton3D=model.find_child("Skeleton3D",true,false)
		check(rig!=null and rig.get_bone_count()==sources[id],"full supplied rig "+id)
		model.free()
	var shifter=load("res://predefined_shifter.gd")
	var profile=ConfigFile.new()
	shifter.write(profile)
	profile.set_value("hero","generation","published-pack-gate")
	profile.save("user://hero.cfg")
	change_scene_to_file("res://front_menu.tscn")
	var enter:Button
	for frame in 6000:
		await process_frame
		if current_scene!=null:
			enter=button(current_scene,"Enter Hub")
			if enter!=null:break
	check(enter!=null,"compact cached content bootstrap opens menu")
	if enter==null:quit(1);return
	enter.pressed.emit()
	var hub=await wait_world("res://world_hub.tscn")
	if hub==null:quit(1);return
	hub.quest_controller.accept_quest()
	check(not hub.hub_scenery.portal_active,"accepted bounty leaves portal dark until the pedestal")
	hub.quest_controller.select_destination("bounty")
	check(hub.hub_scenery.portal_active,"pedestal choice lights portal")
	hub.quest_controller.enter_quest()
	var area=await wait_world("res://goblin_bounty_area.tscn")
	if area==null:quit(1);return
	area.enemies.set_physics_process(false)
	area.set_physics_process(false)
	check(area.enemies.mobs.size()==3,"three native goblins in exported quest")
	for mob in area.enemies.mobs.duplicate():
		area.player.position=mob.body.position+Vector3(0,0,1.1)
		area.locked_target=mob.body
		for attempt in 20:
			if not area.enemies.target_is_alive(mob.body):break
			area._advance_combat_status(6.0)
			area._execute_action_direct("Unarmed Strike")
	check(area.quest_controller.state.defeated.size()==3,"exported normal combat counts all kills")
	await create_timer(3.4).timeout
	if current_scene==area and paused:
		var movie:CanvasLayer=root.get_child(root.get_child_count()-1)
		var story=load("res://story_progress.gd")
		check(movie.has_method("_advance") and movie.dialogue==story.script_for("success"),"first success cinematic in packaged game")
		if not movie.has_method("_advance"):quit(1);return
		for line in movie.dialogue:movie._advance()
	hub=await wait_world("res://world_hub.tscn")
	if hub==null:quit(1);return
	check(not hub.hub_scenery.portal_active,"exported timed return resets portal")
	print("ACTIVE_RELEASE_PACKAGED_GAMEPLAY_OK failures=",failures)
	quit(0 if failures.is_empty() else 1)
