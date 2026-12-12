extends RefCounted
## House rule (not D&D): every origin character has one model, so the model decides
## which type of weapon that character can hold. The class can only narrow it further.
## An origin that is not listed here is not restricted.
const ALLOWED:={
	"unknown_tiefling":["mace","sunforged_scepter"],
	"unknown_aasimar":["greatsword","voidreaver_greatsword"],
	"unknown_sea_elf_archer":["shortbow","longbow","azuremoon_bow"],
	"unknown_gnome":["quarterstaff","mindcrystal_staff"],
	"unknown_sea_elf":["light_crossbow","heavy_crossbow","hand_crossbow","azure_starforged_cannon"],
	"unknown_shifter":[]}
const NAMES:={"unknown_tiefling":"Maces and scepters","unknown_aasimar":"Greatswords","unknown_sea_elf_archer":"Bows",
	"unknown_gnome":"Staves","unknown_sea_elf":"Crossbows and cannons","unknown_shifter":"Bare hands"}
## Classes a character can be. The first one is the original; "" is a place kept for later.
const CLASSES:={
	"unknown_tiefling":["Cleric",""],"unknown_aasimar":["Paladin",""],"unknown_sea_elf_archer":["Rogue",""],
	"unknown_gnome":["Wizard",""],"unknown_shifter":["Monk","Fighter"],"unknown_sea_elf":["Artificer",""]}

static func allows(origin:String,weapon:String)->bool:
	return not ALLOWED.has(origin) or weapon in ALLOWED[origin]

static func weapon_type(origin:String)->String:
	return str(NAMES.get(origin,"Any"))

static func class_open(origin:String,class_id:String)->bool:
	return class_id!="" and class_id in CLASSES.get(origin,[])
