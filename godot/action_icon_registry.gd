extends RefCounted
## Gold monochrome universal gameplay actions vs source-linked color artwork.
const ROOT="res://assets/action_icons/"
const UNIVERSAL={
    "Weapon Attack":"attack","Unarmed Strike":"attack",
    "Dodge":"dodge","Dash":"dash","Disengage":"disengage",
    "Grapple":"grapple","Shove":"shove","Knock Prone":"knock_prone",
    "Hide":"hide","Search":"search",
    "Flurry of Blows":"martial","Shadow Arts: Darkvision":"keen_senses","Shadow Arts: Pass without Trace":"hide","Fangs of the Fire Snake":"fang","Fist of Four Thunders":"lightning","Water Whip":"lightning","Patient Defense":"dodge","Step of the Wind: Dash":"dash","Step of the Wind: Disengage":"disengage",
    "Cunning Dash":"dash","Cunning Disengage":"disengage","Cunning Hide":"hide"}
const SPECIAL={"War Priest":"divine","Second Wind":"healing",
    "Martial Arts Bonus Strike":"martial","Shifting":"shifting",
    "End Shifting":"shifting","Longtooth Bite":"fang",
    "Healing Hands":"healing_hands","Light Bearer":"light_bearer","Fey Ancestry":"fey_ancestry",
    "Trance":"trance","Keen Senses":"keen_senses","Mindcrystal Staff":"mindcrystal_staff",
    "Warding Flare":"warding_flare","Divine Sense":"divine_sense","Lay on Hands":"healing_hands",
    "Magical Tinkering":"mindcrystal_staff","Sneak Attack":"fang","Expertise":"keen_senses",
    "Thieves' Cant":"thieves_cant","Arcane Recovery":"mindcrystal_staff","Unarmored Defense":"unarmored_defense",
    "Martial Arts":"martial_arts","Spellcasting":"spellcasting","Celestial Resistance":"celestial_resistance",
    "Hellish Resistance":"fire","Infernal Legacy":"fire","Child of the Sea":"cold",
    "Friend of the Sea":"cold","Sea Elf Training":"martial","Gnome Cunning":"mindcrystal_staff",
    "Retreat Dash":"retreat","Sustain Witch Bolt":"lightning"}
static func texture_for(id:String)->Texture2D:
    var file:String=str(UNIVERSAL.get(id,SPECIAL.get(id,"")))
    if file=="":return null
    var path:=ROOT+file+".svg"
    return load(path) as Texture2D if ResourceLoader.exists(path) else null
static func is_universal(id:String)->bool:
    return UNIVERSAL.has(id)
