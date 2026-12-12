extends RefCounted
## Where each hub building, character and prop stands. The positions come from
## the markers under "Layout" in hub_decorations.tscn, which are moved in the
## Godot editor. A deleted marker falls back to its original spot below.
const SCENE:="res://hub_decorations.tscn"
## name: [position, yaw in degrees, scale]
const DEFAULTS:={
	"Workshop":[Vector3(29,0,-10),0.0,1.5],
	"Cottage":[Vector3(29,0,11.5),180.0,1.0],
	"MerchantHouse":[Vector3(-29,0,-7),90.0,1.0],
	"Portal":[Vector3(8.5,0,5),180.0,1.0],
	"BountyBoard":[Vector3(1.1,0,6.95),180.0,1.0],
	"Vae":[Vector3(3.5,0,5),-105.0,1.0],
	"TrainingDummy1":[Vector3(36,0,-5),90.0,1.0],
	"TrainingDummy2":[Vector3(38,0,-5),90.0,1.0],
	"TrainingDummy3":[Vector3(37,0,-3),90.0,1.0],
	"TrainingDummy4":[Vector3(40,0,3),90.0,1.0],
	"TrainingDummy5":[Vector3(39,0,10),90.0,1.0],
	"HeroTiefling":[Vector3(-5,0,-5),180.0,1.0],
	"HeroAasimar":[Vector3(0,0,-8),180.0,1.0],
	"HeroSeaElfArcher":[Vector3(-8,0,5),180.0,1.0],
	"HeroGnome":[Vector3(-3,0,7),180.0,1.0],
	"HeroShifter":[Vector3(12,0,-5),180.0,1.0],
	"HeroSeaElfArtificer":[Vector3(-13,0,-5),180.0,1.0]}
const HEROES:={"unknown_tiefling":"HeroTiefling","unknown_aasimar":"HeroAasimar","unknown_sea_elf_archer":"HeroSeaElfArcher","unknown_gnome":"HeroGnome","unknown_shifter":"HeroShifter","unknown_sea_elf":"HeroSeaElfArtificer"}
static var _saved:Dictionary={}
static var _read:=false

static func default_place(id:String)->Transform3D:
	var row:Array=DEFAULTS[id]
	return Transform3D(Basis(Vector3.UP,deg_to_rad(row[1])).scaled(Vector3.ONE*float(row[2])),row[0])

static func place(id:String)->Transform3D:
	if not _read:_load()
	return _saved[id] if _saved.has(id) else default_place(id)

static func hero(id:String)->Transform3D:
	return place(HEROES[id])

## The rescued archer waits beside the path from the portal. A marker named "RescuedArcher"
## under Layout moves him.
static func archer()->Transform3D:
	if not _read:_load()
	if _saved.has("RescuedArcher"):return _saved["RescuedArcher"]
	var gate:Transform3D=place("Portal").orthonormalized()
	return Transform3D(gate.basis*Basis(Vector3.UP,deg_to_rad(-60.0)),gate*Vector3(3.6,0,6.2))

static func _load()->void:
	_read=true
	var scene:Node3D=(load(SCENE) as PackedScene).instantiate() as Node3D
	var layout:=scene.get_node_or_null("Layout") as Node3D
	if layout!=null:
		for marker in layout.get_children():
			if marker is Node3D and (DEFAULTS.has(str(marker.name)) or str(marker.name)=="RescuedArcher"):
				_saved[str(marker.name)]=layout.transform*(marker as Node3D).transform
	scene.free()
