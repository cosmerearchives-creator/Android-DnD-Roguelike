extends Control
## Standalone first-install content bootstrap; never changes source character assets.
## Runs before world prefetch and before any scene that requires downloadable GLBs.
const REPO := "https://github.com/cosmerearchives-creator/Android-DnD-Roguelike"
const MANIFEST_PATH := "res://content-manifest.json"
const HEADERS = ["Accept: application/octet-stream", "User-Agent: ForestsOfHell-Content-Installer"]
var manifest:Dictionary={}
var packs:Array=[]
var index:int=0
var ready_callback:Callable
var transfer:HTTPRequest
var heading:Label
var detail:Label
var progress:ProgressBar
var action:Button
var current_part:String=""
var current_resume:String=""
var starting_byte:int=0
var required_total:int=0
var loading:bool=false
var known_verified:Dictionary={}

func _ready()->void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter=Control.MOUSE_FILTER_STOP
    var backdrop:=ColorRect.new()
    backdrop.color=Color(0.035,0.055,0.060,0.985)
    add_child(backdrop)
    backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var center:=CenterContainer.new()
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(center)
    var stack:=VBoxContainer.new()
    stack.custom_minimum_size=Vector2(420,240)
    stack.add_theme_constant_override("separation",20)
    center.add_child(stack)
    heading=Label.new()
    heading.text="FORESTS OF HELL  •  REQUIRED CONTENT"
    heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    heading.add_theme_font_size_override("font_size",29)
    stack.add_child(heading)
    detail=Label.new()
    detail.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    detail.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    detail.text="Checking installed game assets..."
    stack.add_child(detail)
    progress=ProgressBar.new()
    progress.custom_minimum_size.y=25
    progress.max_value=100
    progress.value=0
    stack.add_child(progress)
    action=Button.new()
    action.text="Download required game assets"
    action.custom_minimum_size.y=65
    action.hide()
    action.pressed.connect(_begin)
    stack.add_child(action)
    transfer=HTTPRequest.new()
    transfer.use_threads=true
    transfer.timeout=0.0
    transfer.max_redirects=12
    transfer.body_size_limit=-1
    transfer.request_completed.connect(_downloaded)
    add_child(transfer)
    set_process(false)

func setup(completed:Callable)->void:
    ready_callback=completed
    if not FileAccess.file_exists(MANIFEST_PATH):
        _failed("Missing base content manifest. Reinstall the official release.")
        return
    var candidate:Variant=JSON.parse_string(FileAccess.get_file_as_string(MANIFEST_PATH))
    if not candidate is Dictionary:
        _failed("Invalid content manifest in installed game.")
        return
    manifest=candidate
    var expected_platform:="android" if OS.has_feature("android") else "windows"
    if str(manifest.get("platform",""))!=expected_platform:
        _failed("Content manifest does not match this platform.")
        return
    var raw:Variant=manifest.get("packs",[])
    if not raw is Array or raw.is_empty():
        _failed("Required content packs are missing from the manifest.")
        return
    var folder:=DirAccess.open("user://")
    if folder==null or folder.make_dir_recursive("assetpacks")!=OK:
        _failed("Unable to create the content download folder.")
        return
    for item in raw:
        if not item is Dictionary:
            _failed("Invalid content entry.")
            return
        var sha:=str(item.get("sha256",""))
        var filename:=str(item.get("file",""))
        var expected_size:=int(item.get("size",0))
        var expected_url:=REPO+"/releases/download/"+str(item.get("release",""))+"/"+filename
        if sha.length()!=64 or filename.get_file()!=filename or not filename.ends_with(".pck") or expected_size<=0 or str(item.get("url",""))!=expected_url or not str(item.get("release","")).begins_with("v"):
            _failed("Content pack manifest failed verification.")
            return
        packs.append(item)
        required_total+=expected_size
    _scan_installed()

func _path(item:Dictionary)->String:
    return "user://assetpacks/"+str(item.get("sha256"))+".pck"

func _verified(item:Dictionary)->bool:
    var path:=_path(item)
    if known_verified.has(path):return true
    if not FileAccess.file_exists(path):return false
    var file:=FileAccess.open(path,FileAccess.READ)
    if file==null:return false
    var length:=file.get_length()
    file.close()
    if length!=int(item.get("size",0)):return false
    if FileAccess.get_sha256(path)!=str(item.get("sha256")):return false
    known_verified[path]=true
    return true

func _scan_installed()->void:
    index=0
    var missing_bytes:int=0
    for item in packs:
        if not _verified(item):
            missing_bytes+=int(item.get("size",0))
    if missing_bytes==0:
        _activate_packs()
        return
    detail.text="First-time setup needs %.2f GB of original-quality models, animations, and scenery.\nDownloaded packs are retained for future versions; only changed packs download again." % (float(missing_bytes)/1000000000.0)
    action.text="Download required assets (%.2f GB)" % (float(missing_bytes)/1000000000.0)
    action.show()
    progress.value=0

func _begin()->void:
    if loading:return
    action.hide()
    loading=true
    set_process(true)
    _next()

func _next()->void:
    while index<packs.size() and _verified(packs[index]):
        index+=1
    if index>=packs.size():
        loading=false
        set_process(false)
        _activate_packs()
        return
    var item:Dictionary=packs[index]
    var base:=_path(item)
    current_part=base+".part"
    current_resume=base+".resume"
    starting_byte=0
    if FileAccess.file_exists(current_part):
        var f:=FileAccess.open(current_part,FileAccess.READ)
        if f!=null:
            starting_byte=f.get_length()
            f.close()
        if starting_byte>=int(item.get("size",0)):
            DirAccess.remove_absolute(ProjectSettings.globalize_path(current_part))
            starting_byte=0
    var request_headers:=PackedStringArray(HEADERS)
    if starting_byte>0:
        request_headers.append("Range: bytes=%d-" % starting_byte)
    if FileAccess.file_exists(current_resume):
        DirAccess.remove_absolute(ProjectSettings.globalize_path(current_resume))
    transfer.download_file=current_resume if starting_byte>0 else current_part
    var name:=str(item.get("id","Game content"))
    detail.text="Downloading %s (%d of %d)\nResumable and checksum-verified" % [name,index+1,packs.size()]
    if transfer.request(str(item.get("url","")),request_headers)!=OK:
        _failed("Could not start %s download. Retry when connected." % name)

func _process(_delta:float)->void:
    if not loading or index>=packs.size():return
    var bytes_done:int=0
    for i in range(index):
        bytes_done+=int(packs[i].get("size",0))
    bytes_done+=starting_byte+int(transfer.get_downloaded_bytes())
    if required_total>0:
        progress.value=clampf(100.0*float(bytes_done)/float(required_total),0,99.0)

func _downloaded(result:int,response:int,_headers:PackedStringArray,_body:PackedByteArray)->void:
    if not loading or index>=packs.size():return
    var item:Dictionary=packs[index]
    if result!=HTTPRequest.RESULT_SUCCESS or (response!=200 and response!=206):
        _failed("Download interrupted (HTTP %d). Retry to resume the current pack." % response)
        return
    if starting_byte>0:
        if response==206:
            var source:=FileAccess.open(current_resume,FileAccess.READ)
            var target:=FileAccess.open(current_part,FileAccess.READ_WRITE)
            if source==null or target==null:
                _failed("Cannot resume the partial content download.")
                return
            target.seek_end()
            while not source.eof_reached():
                var chunk:=source.get_buffer(65536)
                if chunk.is_empty():break
                target.store_buffer(chunk)
            source.close()
            target.close()
            DirAccess.remove_absolute(ProjectSettings.globalize_path(current_resume))
        else:
            # The server ignored the Range header; use its full response.
            DirAccess.remove_absolute(ProjectSettings.globalize_path(current_part))
            if DirAccess.rename_absolute(ProjectSettings.globalize_path(current_resume),ProjectSettings.globalize_path(current_part))!=OK:
                _failed("Cannot replace an incomplete content download.")
                return
    var partial:=FileAccess.open(current_part,FileAccess.READ)
    if partial==null:
        _failed("Downloaded content is missing from storage.")
        return
    var actual_size:=partial.get_length()
    partial.close()
    if actual_size!=int(item.get("size",0)):
        _failed("Content download is incomplete. Retry to resume.")
        return
    if FileAccess.get_sha256(current_part)!=str(item.get("sha256","")):
        DirAccess.remove_absolute(ProjectSettings.globalize_path(current_part))
        _failed("Content checksum mismatch; deleted damaged data. Retry.")
        return
    var final_path:=_path(item)
    if FileAccess.file_exists(final_path):
        DirAccess.remove_absolute(ProjectSettings.globalize_path(final_path))
    if DirAccess.rename_absolute(ProjectSettings.globalize_path(current_part),ProjectSettings.globalize_path(final_path))!=OK:
        _failed("Could not install verified content file.")
        return
    known_verified[final_path]=true
    index+=1
    _next()

func _activate_packs()->void:
    detail.text="Mounting verified game content..."
    for item in packs:
        if not _verified(item):
            _failed("A required content pack is missing or damaged.")
            return
        if not ProjectSettings.load_resource_pack(ProjectSettings.globalize_path(_path(item)),false):
            _failed("Verified pack could not be mounted: "+str(item.get("id","unknown")))
            return
    progress.value=100.0
    queue_free()
    if ready_callback.is_valid():ready_callback.call_deferred()

func _failed(message:String)->void:
    loading=false
    set_process(false)
    detail.text=message
    action.text="Retry content download"
    action.show()
    push_warning("Content installer: "+message)
