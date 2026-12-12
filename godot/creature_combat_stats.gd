extends RefCounted
## 2014 D&D 5e basic creature stats; imported GLBs do not contain gameplay stats.
## Gameplay uses these exact data fields; the Bestiary descriptions are not data.
const FEET_TO_METERS := 0.3048
const CORE=preload("res://character_rules.gd")
const MONSTERS := {
    "Goblin Warrior": {
        "ac": 15, "hp": 7, "speed_ft": 30, "size":"Small",
        "strength":8,"dexterity":14,"constitution":10,"intelligence":10,"wisdom":8,"charisma":8,
        "attack_bonus": 4, "damage_dice": 1, "damage_sides": 6,
        "damage_bonus": 2, "attack_type": "slashing", "attack_label": "Scimitar",
        "reach_ft": 5, "aggressive": true, "notice_m": 9.0, "darkvision_ft":60.0,
        "attack_interval": 1.5, "xp": 50
    },
    # 2014 5e Bandit stat block for randomly generated playable-race hostiles;
    # the historical 1.5s prototype interval is preserved until true 5e turns.
    "Hostile Adventurer": {
        "ac": 12, "hp": 11, "speed_ft": 30, "size":"Medium",
        "strength":11,"dexterity":12,"constitution":12,"intelligence":10,"wisdom":10,"charisma":10,
        "attack_bonus": 3, "damage_dice": 1, "damage_sides": 6,
        "damage_bonus": 1, "attack_type": "slashing", "attack_label": "Scimitar",
        "reach_ft": 5, "aggressive": true, "notice_m": 9.0,
        "attack_interval": 1.5, "xp": 25
    },
    "Twig Blight": {
        "ac": 13, "hp": 4, "speed_ft": 20, "size":"Small",
        "strength":6,"dexterity":13,"constitution":12,"intelligence":4,"wisdom":8,"charisma":3,
        "attack_bonus": 3, "damage_dice": 1, "damage_sides": 4,
        "damage_bonus": 1, "attack_type": "piercing", "attack_label": "Claws",
        "reach_ft": 5, "aggressive": true, "notice_m": 7.0, "blindsight_ft":60.0,
        "attack_interval": 1.5, "xp": 25
    },
    "Fire Beetle": {
        "ac": 13, "hp": 4, "speed_ft": 30, "size":"Small",
        "strength":8,"dexterity":10,"constitution":12,"intelligence":1,"wisdom":7,"charisma":3,
        "attack_bonus": 1, "damage_dice": 1, "damage_sides": 6,
        "damage_bonus": -1, "attack_type": "piercing", "attack_label": "Bite",
        "reach_ft": 5, "aggressive": true, "notice_m": 6.0, "blindsight_ft":30.0,
        "attack_interval": 1.5, "xp": 10
    },
    "Kobold": {
        "ac": 12, "hp": 5, "speed_ft": 30, "size":"Small",
        "strength":7,"dexterity":15,"constitution":9,"intelligence":8,"wisdom":7,"charisma":8,
        "attack_bonus": 4, "damage_dice": 1, "damage_sides": 4,
        "damage_bonus": 2, "attack_type": "piercing", "attack_label": "Dagger",
        "reach_ft": 5, "aggressive": true, "notice_m": 9.0, "darkvision_ft":60.0,
        "pack_tactics": true, "creature_type":"humanoid", "attack_interval": 1.5, "xp": 25
    },
    "Hobgoblin": {
        "ac": 18, "hp": 11, "speed_ft": 30, "size":"Medium",
        "strength":13,"dexterity":12,"constitution":12,"intelligence":10,"wisdom":10,"charisma":9,
        "attack_bonus": 3, "damage_dice": 1, "damage_sides": 8,
        "damage_bonus": 1, "attack_type": "slashing", "attack_label": "Strike",
        "reach_ft": 5, "aggressive": true, "notice_m": 12.0, "darkvision_ft":60.0,
        "martial_advantage_dice": 2, "creature_type":"humanoid", "attack_interval": 1.5, "xp": 100
    },
    # 2014 Monster Manual Ogre (CR 2). The axe ogre carries a greataxe in place of the
    # greatclub, with the same attack and damage dice.
    "Axe Ogre": {
        "ac": 11, "hp": 59, "speed_ft": 40, "size":"Large",
        "strength":19,"dexterity":8,"constitution":16,"intelligence":5,"wisdom":7,"charisma":7,
        "attack_bonus": 6, "damage_dice": 2, "damage_sides": 8,
        "damage_bonus": 4, "attack_type": "slashing", "attack_label": "Greataxe",
        "reach_ft": 5, "aggressive": true, "notice_m": 14.0, "darkvision_ft":60.0,
        "creature_type":"giant", "attack_interval": 2.5, "xp": 450
    },
    # HOMEBREW (approved): an Ogre that also hurls boulders. Same body as the Ogre; the
    # boulder is +6, 60/240 ft, 2d10+4 bludgeoning; it slams in melee when you are close.
    "Boulder Ogre": {
        "ac": 11, "hp": 59, "speed_ft": 40, "size":"Large",
        "strength":19,"dexterity":8,"constitution":16,"intelligence":5,"wisdom":7,"charisma":7,
        "attack_bonus": 6, "damage_dice": 2, "damage_sides": 8,
        "damage_bonus": 4, "attack_type": "bludgeoning", "attack_label": "Slam",
        "reach_ft": 5, "aggressive": true, "notice_m": 26.0, "darkvision_ft":60.0,
        "thrown_attack": true, "thrown_label": "Boulder", "thrown_dice": 2, "thrown_sides": 10,
        "thrown_bonus": 4, "thrown_range_ft": 60, "thrown_long_range_ft": 240,
        "creature_type":"giant", "attack_interval": 2.5, "xp": 450
    },
    # 2014 Monster Manual Skeleton (CR 1/4) armed with its shortbow: +4, 80/320 ft, 1d6+2
    # piercing; its shortsword is the melee attack. Undead, so Turn Undead works on it.
    # (Vulnerability to bludgeoning is not modelled yet.)
    "Skeleton Archer": {
        "ac": 13, "hp": 13, "speed_ft": 30, "size":"Medium",
        "strength":10,"dexterity":14,"constitution":15,"intelligence":6,"wisdom":8,"charisma":5,
        "attack_bonus": 4, "damage_dice": 1, "damage_sides": 6,
        "damage_bonus": 2, "attack_type": "piercing", "attack_label": "Shortsword",
        "reach_ft": 5, "aggressive": true, "notice_m": 22.0, "darkvision_ft":60.0,
        "thrown_attack": true, "thrown_label": "Arrow", "thrown_dice": 1, "thrown_sides": 6,
        "thrown_bonus": 2, "thrown_range_ft": 80, "thrown_long_range_ft": 320,
        "thrown_projectile": "arrow", "throw_seconds": 1.6,
        "condition_immunities":["poisoned","exhaustion"],
        "creature_type":"undead", "attack_interval": 1.5, "xp": 50
    },
    "Wolf": {
        "ac": 13, "hp": 11, "speed_ft": 40, "size":"Medium",
        "strength":12,"dexterity":15,"constitution":12,"intelligence":3,"wisdom":12,"charisma":6,
        "attack_bonus": 4, "damage_dice": 2, "damage_sides": 4,
        "damage_bonus": 2, "attack_type": "piercing", "attack_label": "Bite",
        "reach_ft": 5, "aggressive": true, "notice_m": 9.0,
        "attack_interval": 1.5, "xp": 50
    }
}
# Temporary test-character profile; character-class/equipment stats will replace it.
const TEST_PLAYER := {"ac": 10, "hp": 20, "attack_bonus": 4,
    "damage_dice": 1, "damage_sides": 6, "damage_bonus": 2, "reach_ft": 5}

static func get_monster(kind: String) -> Dictionary:
    return MONSTERS.get(kind, {}).duplicate()

static func attack_roll(rng: RandomNumberGenerator, bonus: int, ac: int) -> Dictionary:
    var natural := rng.randi_range(1, 20)
    return {"natural":natural, "total":natural+bonus,
        "hit":natural==20 or (natural!=1 and natural+bonus>=ac),
        "critical":natural==20}

static func attack_roll_with_advantage(rng:RandomNumberGenerator,bonus:int,ac:int,advantage:bool=false,disadvantage:bool=false,halfling_lucky:bool=false)->Dictionary:
    var roll:Dictionary=CORE.roll_d20(rng,bonus,advantage,disadvantage,halfling_lucky)
    roll["hit"]=int(roll.natural)==20 or (int(roll.natural)!=1 and int(roll.total)>=ac)
    roll["critical"]=int(roll.natural)==20
    return roll

static func d20_hit(rng: RandomNumberGenerator, bonus: int, ac: int) -> bool:
    return bool(attack_roll(rng,bonus,ac).hit)

static func damage_roll(rng: RandomNumberGenerator, profile: Dictionary,
        critical: bool = false) -> int:
    var damage := int(profile.get("damage_bonus", 0))
    # 2014 5e critical hit: double the damage dice, NOT the modifier.
    var count := int(profile.get("damage_dice", 1))*(2 if critical else 1)
    for die in count:
        var sides:=int(profile.get("damage_sides",4))
        var rolled:=rng.randi_range(1,sides)
        if rolled<=2 and bool(profile.get("reroll_low_weapon_dice",false)):
            rolled=rng.randi_range(1,sides)
        damage+=rolled
    return maxi(damage, 0)
