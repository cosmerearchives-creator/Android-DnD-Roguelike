extends RefCounted
## Single stable spell-ID -> icon resource lookup for creator, HUD, spellbook and menus.
## Art is original 256x256 SVG. Never duplicate or regenerate per UI surface.
const ROOT="res://assets/spell_icons/"
const PATHS={
    "Acid Splash":"acid_splash.svg",
    "Chill Touch":"chill_touch.svg",
    "Fire Bolt":"fire_bolt.svg",
    "Poison Spray":"poison_spray.svg",
    "Ray of Frost":"ray_of_frost.svg",
    "Shocking Grasp":"shocking_grasp.svg",
    "Blade Ward":"blade_ward.svg",
    "True Strike":"true_strike.svg",
    "Light":"light.svg",
    "Minor Illusion":"minor_illusion.svg",
    "Burning Hands":"burning_hands.svg",
    "Chromatic Orb":"chromatic_orb.svg",
    "Magic Missile":"magic_missile.svg",
    "Ray of Sickness":"ray_of_sickness.svg",
    "Thunderwave":"thunderwave.svg",
    "Witch Bolt":"witch_bolt.svg",
    "Mage Armor":"mage_armor.svg",
    "Shield":"shield.svg",
    "False Life":"false_life.svg",
    "Protection from Evil and Good":"protection_from_evil_and_good.svg",
    "Sleep":"sleep.svg",
    "Grease":"grease.svg",
    "Fog Cloud":"fog_cloud.svg",
    "Expeditious Retreat":"expeditious_retreat.svg",
    "Longstrider":"longstrider.svg",
    "Jump":"jump.svg",
    "Detect Magic":"detect_magic.svg"
}
static func path_for(spell_name:String)->String:
    var file:=str(PATHS.get(spell_name,spell_name.to_lower().replace(" ","_")+".svg"))
    var path:=ROOT+file
    return path if ResourceLoader.exists(path) else ""

static func texture_for(spell_name:String)->Texture2D:
    var path:=path_for(spell_name)
    return load(path) as Texture2D if not path.is_empty() else null
