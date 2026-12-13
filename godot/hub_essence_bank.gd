extends RefCounted
## Shared six-character Essence ledger. Amounts are stored in copper-precision
## integers (100 = 1 Essence), so 1 gp converts to exactly 1 Essence.
const SAVE="user://hub_essence_bank.json"
const ROSTER=preload("res://hub_party_roster.gd")
const PROFILE=preload("res://character_profile.gd")
const WEAPONS=preload("res://weapon_stats.gd")
const PRICES_CP={
    "leather_armor":1000,"chain_mail":7500,"scale_mail":5000,"shield":1000,
    "hide_armor":1000,"chain_shirt":5000,"studded_leather":4500,
    "backpack":200,"bedroll":100,"mess_kit":20,"tinderbox":50,
    "torch":1,"ration":50,"waterskin":20,"rope_hemp":100,
    "thieves_tools":2500,"tinker_tools":5000,"smith_tools":2000,
    "burglars_pack":1600,"crossbow_bolt":5,"arrow":5,"sling_bullet":1,
    "spellbook":5000,"component_pouch":2500,"arcane_focus":1000,
    "holy_water":2500,"ink":1000,"quill":2,"pouch":50,
    "padded":500,"breastplate":40000,"half_plate":75000,"ring_mail":3000,"splint":20000,"plate":150000,
    "robe_of_wisdom":50000,"potion_healing":5000,"potion_greater_healing":15000,
    "potion_superior_healing":50000,"potion_supreme_healing":135000,"healing_berry":500
}
static func _blank()->Dictionary:
    return {"schema":1,"essence_cp":0,"starting_grants":{},"portal_loot":[],"unpriced_portal":[],"transactions":[]}
static func read()->Dictionary:
    if not FileAccess.file_exists(SAVE):return _blank()
    var parsed:Variant=JSON.parse_string(FileAccess.get_file_as_string(SAVE))
    if not parsed is Dictionary:return _blank()
    var state:Dictionary=_blank()
    state.merge(parsed,true)
    return state
static func _store(state:Dictionary)->bool:
    var output:=FileAccess.open(SAVE,FileAccess.WRITE)
    if output==null:return false
    output.store_string(JSON.stringify(state))
    output.close()
    return true
static func amount()->float:
    return float(int(read().get("essence_cp",0)))/100.0
static func _unit_value(id:String)->int:
    if PRICES_CP.has(id):return int(PRICES_CP[id])
    var weapon:Dictionary=WEAPONS.data(id)
    if not weapon.is_empty():return roundi(float(weapon.get("cost_gp",0.0))*100.0)
    return -1
static func _starter_items(id:String)->Dictionary:
    var hero:Dictionary=ROSTER.hero(id)
    var character_class:String=str(hero.get("class",""))
    var background:String=str(hero.get("background","Unselected"))
    var choice:Array=[]
    match id:
        "unknown_tiefling","unknown_aasimar":choice=[0,0]
        "unknown_sea_elf_archer","unknown_sea_elf":choice=[0,0,0]
    var gear:Dictionary=PROFILE.equipment_from_choices(character_class,choice,background) if not choice.is_empty() else {}
    if id=="unknown_gnome":gear={"mindcrystal_staff":1}
    return gear
static func grant_starters()->Dictionary:
    ROSTER.initialize()
    var state:Dictionary=read()
    var grants:Dictionary=state.get("starting_grants",{})
    var altered:=false
    for row in ROSTER.ENTRIES:
        var id:String=str(row.id)
        if grants.has(id):continue
        var hero:Dictionary=ROSTER.hero(id)
        var background:String=str(hero.get("background","Unselected"))
        var starting_gp:int=int(hero.get("starting_gold",PROFILE.BACKGROUNDS.get(background,{}).get("gold",0)))
        var copper:int=starting_gp*100
        var unresolved:Array=[]
        var converted:Dictionary={}
        for item in _starter_items(id):
            var name:String=str(item)
            if name=="common_clothes" or name=="mindcrystal_staff":continue
            var count:int=int(_starter_items(id)[item])
            if not WEAPONS.data(name).is_empty():continue
            var value:int=_unit_value(name)
            if value<0:
                unresolved.append({"item":name,"count":count})
                continue
            copper+=count*value
            converted[name]=count*value
        grants[id]={"essence_cp":copper,"background_cp":starting_gp*100,
                    "converted":converted,"unpriced":unresolved}
        state["essence_cp"]=int(state["essence_cp"])+copper
        altered=true
    state["starting_grants"]=grants
    if altered:
        (state["transactions"] as Array).append({"kind":"starting_grants","total_cp":int(state["essence_cp"])})
        if not _store(state):push_error("Essence starter grants could not be saved")
    return state
static func credit_gp(value:float,reason:String="reward")->bool:
    if value<0.0:return false
    var state:Dictionary=read()
    var cp:int=roundi(value*100.0)
    state["essence_cp"]=int(state["essence_cp"])+cp
    (state["transactions"] as Array).append({"kind":"deposit","reason":reason,"cp":cp})
    return _store(state)
static func purchase_gp(value:float,reason:String="purchase")->bool:
    if value<0.0:return false
    var state:Dictionary=read()
    var cp:int=roundi(value*100.0)
    if cp>int(state["essence_cp"]):return false
    state["essence_cp"]=int(state["essence_cp"])-cp
    (state["transactions"] as Array).append({"kind":"purchase","reason":reason,"cp":cp})
    return _store(state)
static func record_portal_loot(id:String,count:int=1)->bool:
    if id.is_empty() or count<1:return false
    var state:Dictionary=read()
    (state["portal_loot"] as Array).append({"id":id,"count":count})
    return _store(state)
static func settle_portal_loot()->Dictionary:
    var state:Dictionary=read()
    var harvested:Array=state.get("portal_loot",[])
    var unpriced:Array=state.get("unpriced_portal",[])
    var copper:int=0
    for item in harvested:
        if not item is Dictionary:continue
        var id:String=str(item.get("id",""))
        var count:int=maxi(1,int(item.get("count",1)))
        var value:int=_unit_value(id)
        if value<0:
            unpriced.append({"item":id,"count":count})
        else:
            copper+=value*count
    state["portal_loot"]=[]
    state["unpriced_portal"]=unpriced
    state["essence_cp"]=int(state["essence_cp"])+copper
    (state["transactions"] as Array).append({"kind":"portal_return","cp":copper,"pending_unpriced":unpriced.size()})
    if not _store(state):return {"ok":false,"credited_cp":0}
    return {"ok":true,"credited_cp":copper,"unpriced":unpriced.size(),"items":harvested}
