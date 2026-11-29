extends SceneTree
func _initialize()->void:call_deferred("_run")
func _run()->void:
    var manager=root.get_node_or_null("ForestLoading")
    assert(manager!=null)
    manager.play_menu_music()
    assert(manager.music_context=="menu")
    assert(manager.music_player!=null)
    var menu_stream:AudioStreamMP3=manager.music_player.stream
    assert(menu_stream!=null and menu_stream.loop)
    assert(manager.music_player.volume_db<=-24.0)
    manager.play_world_music()
    assert(manager.music_context=="world")
    var world_stream:AudioStreamMP3=manager.music_player.stream
    assert(world_stream!=null and world_stream.loop and world_stream!=menu_stream)
    manager.play_menu_music()
    assert(manager.music_context=="menu")
    assert(manager.music_player.stream==menu_stream)
    assert(manager.music_player.process_mode==Node.PROCESS_MODE_ALWAYS)
    print("MUSIC_V217_OK menu -> adventure -> menu with repeat enabled, -26dB, single persistent player")
    quit(0)
