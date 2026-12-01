extends SceneTree
const MODE=preload("res://world_diagnostic_mode.gd")
func _initialize()->void:
 assert(MODE.OPTIONS.size()==6)
 for item in MODE.OPTIONS:
  var enemies:bool=MODE.skip_enemies(item)
  var cover:bool=MODE.skip_cover(item)
  var scenery:bool=MODE.skip_scenery(item)
  match item:
   MODE.NORMAL:assert(not enemies and not cover and not scenery)
   MODE.NO_ENEMIES:assert(enemies and not cover and not scenery)
   MODE.NO_GROUND_COVER:assert(not enemies and cover and not scenery)
   MODE.NO_SCENERY:assert(not enemies and not cover and scenery)
   MODE.SCENERY_ONLY:assert(enemies and cover and not scenery)
   MODE.MINIMAL:assert(enemies and cover and scenery)
   _:assert(false)
 print("MOBILE_DIAGNOSTIC_MODES_V248_OK six isolated world modes without modifying saved settings")
 quit(0)
