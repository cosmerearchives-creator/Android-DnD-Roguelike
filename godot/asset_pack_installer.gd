extends Control
## Standalone first-install content bootstrap; never changes source character assets.
## Runs before world prefetch and before any scene that requires downloadable GLBs.
const REPO := "https://github.com/cosmerearchives-creator/Android-DnD-Roguelike"
const MANIFEST_PATH := "res://content-manifest.json"
## Successful SHA-256 validations are persisted by digest, byte count and
## file modification time. They can be reused on future launches without
## synchronously reading ~2 GB again. Changed files are re-hashed.
const VERIFY_CACHE_PATH := "user://assetpacks/verification-cache.cfg"
const BOOT_DIAGNOSTICS_PATH := "user://assetpacks/startup-checkpoint.cfg"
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
var known_invalid:Dictionary={}
var trusted_cache:Dictionary={}
var scan_thread:Thread
var download_verify_thread:Thread
var stop_lock:=Mutex.new()
var stop_workers:bool=false
var full_hash_checks:int=0
var scan_active:bool=false
var last_incomplete_stage:String=""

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
    _read_verification_cache()

func _exit_tree()->void:
    stop_lock.lock()
    stop_workers=true
    stop_lock.unlock()
    if scan_thread!=null:
        scan_thread.wait_to_finish()
        scan_thread=null
    if download_verify_thread!=null:
        download_verify_thread.wait_to_finish()
        download_verify_thread=null

func _should_stop()->bool:
    stop_lock.lock()
    var result:bool=stop_workers
    stop_lock.unlock()
    return result

## Cancellable 1 MiB streaming SHA-256. Existing packs and fresh downloads
## both hash away from the render/UI thread, using bounded I/O buffers.
func _sha256_file(path:String)->String:
    var file:=FileAccess.open(path,FileAccess.READ)
    if file==null:return ""
    var digest:=HashingContext.new()
    if digest.start(HashingContext.HASH_SHA256)!=OK:return ""
    while not file.eof_reached():
        if _should_stop():return ""
        var chunk:=file.get_buffer(1024*1024)
        if chunk.is_empty():break
        if digest.update(chunk)!=OK:return ""
    file.close()
    return digest.finish().hex_encode()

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
    var previous:=ConfigFile.new()
    if previous.load(BOOT_DIAGNOSTICS_PATH)==OK:
        var stage:=str(previous.get_value("boot","stage",""))
        if stage.begins_with("verifying") or stage.begins_with("mounting"):
            last_incomplete_stage=stage
            print("CONTENT_BOOT_PREVIOUS_INTERRUPTED_STAGE ",stage)
    _scan_installed()

func _scan_note()->String:
    return "" if last_incomplete_stage.is_empty() else "\nPrevious startup stopped during: "+last_incomplete_stage

func _checkpoint(stage:String)->void:
    var cfg:=ConfigFile.new()
    cfg.load(BOOT_DIAGNOSTICS_PATH)
    cfg.set_value("boot","stage",stage)
    cfg.set_value("boot","timestamp_utc",Time.get_datetime_string_from_system(true))
    if cfg.save(BOOT_DIAGNOSTICS_PATH)!=OK:
        push_warning("Content installer could not write startup checkpoint.")
    print("CONTENT_BOOT_STAGE ",stage)

func _path(item:Dictionary)->String:
    return "user://assetpacks/"+str(item.get("sha256"))+".pck"

func _read_verification_cache()->void:
    trusted_cache.clear()
    var cfg:=ConfigFile.new()
    if cfg.load(VERIFY_CACHE_PATH)!=OK:return
    if not cfg.has_section("verified"):return
    for digest in cfg.get_section_keys("verified"):
        var proof:Variant=cfg.get_value("verified",digest,{})
        if proof is Dictionary:trusted_cache[digest]=proof

func _write_verification_cache()->void:
    var cfg:=ConfigFile.new()
    for digest in trusted_cache:
        cfg.set_value("verified",digest,trusted_cache[digest])
    if cfg.save(VERIFY_CACHE_PATH)!=OK:
        push_warning("Content verifier could not persist its scan cache.")

func _cache_matches(item:Dictionary,path:String,actual_size:int,stamp:int)->bool:
    var proof:Variant=trusted_cache.get(str(item.get("sha256","")),{})
    return proof is Dictionary and int(proof.get("size",-1))==actual_size and int(proof.get("modified",-1))==stamp and actual_size==int(item.get("size",0)) and FileAccess.file_exists(path)

func _trust(item:Dictionary,path:String,actual_size:int,stamp:int)->void:
    known_invalid.erase(path)
    known_verified[path]=true
    var digest:=str(item.get("sha256",""))
    var proof:Dictionary={"size":actual_size,"modified":stamp}
    if trusted_cache.get(digest,{})!=proof:
        trusted_cache[digest]=proof
        _write_verification_cache()

func _verified(item:Dictionary)->bool:
    var path:=_path(item)
    if known_verified.has(path):return true
    if known_invalid.has(path):return false
    if not FileAccess.file_exists(path):return false
    var file:=FileAccess.open(path,FileAccess.READ)
    if file==null:return false
    var length:=file.get_length()
    file.close()
    if length!=int(item.get("size",0)):return false
    var stamp:=int(FileAccess.get_modified_time(path))
    if not _cache_matches(item,path,length,stamp):
        full_hash_checks+=1
        if FileAccess.get_sha256(path)!=str(item.get("sha256","")):return false
    _trust(item,path,length,stamp)
    return true

## Existing packs with no verification receipt are checked on a worker thread.
## Godot's UI remains responsive and the OS will not see a multi-GB hash loop
## blocking the Android main thread every time the game opens.
func _scan_installed()->void:
    if scan_active:return
    scan_active=true
    known_verified.clear()
    known_invalid.clear()
    index=0
    action.hide()
    detail.text="Checking previously downloaded assets...\nVerifying new or modified files in the background."+_scan_note()
    _checkpoint("verifying")
    progress.value=0
    var entries:Array=[]
    for item in packs:
        var path:=_path(item)
        entries.append({
            "path":path,
            "sha256":str(item.get("sha256","")),
            "size":int(item.get("size",0)),
            "proof":trusted_cache.get(str(item.get("sha256","")),{})
        })
    scan_thread=Thread.new()
    var status:=scan_thread.start(_scan_worker.bind(entries))
    if status!=OK:
        scan_active=false
        scan_thread=null
        _failed("Unable to start the content verification worker. Please retry.")

## Worker code only uses file reads and immutable snapshots; scene/UI updates
## are marshalled to the main thread using call_deferred.
func _scan_worker(entries:Array)->void:
    var results:Array=[]
    for spec in entries:
        if _should_stop():return
        var path:String=spec["path"]
        var expected:int=spec["size"]
        var sha:String=spec["sha256"]
        var actual:int=-1
        var stamp:int=-1
        var valid:bool=false
        var hashed:bool=false
        if FileAccess.file_exists(path):
            var file:=FileAccess.open(path,FileAccess.READ)
            if file!=null:
                actual=file.get_length()
                file.close()
                if actual==expected:
                    stamp=int(FileAccess.get_modified_time(path))
                    var proof:Variant=spec["proof"]
                    if proof is Dictionary and int(proof.get("size",-1))==actual and int(proof.get("modified",-1))==stamp:
                        valid=true
                    else:
                        hashed=true
                        valid=_sha256_file(path)==sha
        results.append({"path":path,"sha256":sha,"size":expected,"stamp":stamp,"valid":valid,"hashed":hashed})
        call_deferred("_scan_progress",results.size(),entries.size(),results.back())
    if not _should_stop():call_deferred("_scan_finished",results)

func _scan_progress(done:int,total:int,entry:Dictionary)->void:
    if not scan_active or not is_inside_tree():return
    # Persist each newly verified pack immediately. If Android closes in the
    # middle of a legacy 2 GB scan, earlier hashes do not have to repeat.
    if bool(entry.get("valid",false)) and bool(entry.get("hashed",false)):
        var sha:String=entry["sha256"]
        var proof:Dictionary={"size":int(entry["size"]),"modified":int(entry["stamp"])}
        if trusted_cache.get(sha,{})!=proof:
            trusted_cache[sha]=proof
            _write_verification_cache()
    detail.text=("Checking saved game assets... %d of %d\nOriginal files and completed downloads are preserved." % [done,total])+_scan_note()
    progress.value=100.0*float(done)/maxf(float(total),1.0)

func _scan_finished(results:Array)->void:
    if scan_thread!=null:
        scan_thread.wait_to_finish()
        scan_thread=null
    if not is_inside_tree():return
    scan_active=false
    var missing_bytes:int=0
    var cache_changed:bool=false
    for result in results:
        var path:String=result["path"]
        var sha:String=result["sha256"]
        if bool(result["hashed"]):full_hash_checks+=1
        if bool(result["valid"]):
            known_verified[path]=true
            var proof:Dictionary={"size":int(result["size"]),"modified":int(result["stamp"])}
            if trusted_cache.get(sha,{})!=proof:
                trusted_cache[sha]=proof
                cache_changed=true
        else:
            known_invalid[path]=true
            missing_bytes+=int(result["size"])
            if trusted_cache.has(sha):
                trusted_cache.erase(sha)
                cache_changed=true
    if cache_changed:_write_verification_cache()
    print("CONTENT_SCAN_OK packs=",results.size()," full_sha256_checks=",full_hash_checks," missing_bytes=",missing_bytes)
    _checkpoint("scan_complete")
    if missing_bytes==0:
        _activate_packs()
        return
    detail.text="Required assets missing or changed: %.2f GB.\nDownloaded packs are kept and reused across versions." % (float(missing_bytes)/1000000000.0)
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
        if starting_byte==int(item.get("size",0)):
            # A previous launch may have been interrupted after downloading
            # every byte but before checksum verification. Never delete and
            # redownload a complete .part; verify it locally instead.
            _start_download_worker(item,200,0)
            return
        if starting_byte>int(item.get("size",0)):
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
    _start_download_worker(item,response,starting_byte)

func _start_download_worker(item:Dictionary,response:int,previous_size:int)->void:
    if download_verify_thread!=null:return
    var name:=str(item.get("id","unknown"))
    _checkpoint("verifying_download_"+name)
    detail.text="Finishing %s...\\nResuming and checking the download in the background." % name
    var spec:Dictionary={
        "part":current_part,
        "resume":current_resume,
        "previous_size":previous_size,
        "response":response,
        "expected_size":int(item.get("size",0)),
        "sha256":str(item.get("sha256",""))
    }
    download_verify_thread=Thread.new()
    var error:=download_verify_thread.start(_process_download_worker.bind(spec))
    if error!=OK:
        download_verify_thread=null
        _failed("Unable to start content verification. Retry.")

func _process_download_worker(spec:Dictionary)->void:
    var path:String=spec["part"]
    var resume:String=spec["resume"]
    var previous_size:int=spec["previous_size"]
    var response:int=spec["response"]
    var outcome:Dictionary={"ok":false,"message":"","remove":false}
    if previous_size>0:
        if response==206:
            call_deferred("_download_status","Combining resumed download in the background...")
            var source:=FileAccess.open(resume,FileAccess.READ)
            var target:=FileAccess.open(path,FileAccess.READ_WRITE)
            if source==null or target==null:
                outcome["message"]="Cannot resume the partial content download."
            else:
                target.seek_end()
                var stopped:bool=false
                while not source.eof_reached():
                    if _should_stop():
                        stopped=true
                        break
                    var chunk:=source.get_buffer(1024*1024)
                    if chunk.is_empty():break
                    target.store_buffer(chunk)
                source.close()
                target.close()
                if stopped:return
                if DirAccess.remove_absolute(ProjectSettings.globalize_path(resume))!=OK:
                    outcome["message"]="Cannot clean up resumed download."
        else:
            # A web server can ignore the Range request and send a full 200.
            if FileAccess.file_exists(path):
                DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
            if DirAccess.rename_absolute(ProjectSettings.globalize_path(resume),ProjectSettings.globalize_path(path))!=OK:
                outcome["message"]="Cannot replace an incomplete content download."
    if str(outcome["message"]).is_empty():
        var partial:=FileAccess.open(path,FileAccess.READ)
        if partial==null:
            outcome["message"]="Downloaded content is missing from storage."
        else:
            var actual_size:=partial.get_length()
            partial.close()
            if actual_size!=int(spec["expected_size"]):
                outcome["message"]="Content download is incomplete. Retry to resume."
            else:
                call_deferred("_download_status","Checking content checksum in the background...")
                if _sha256_file(path)==str(spec["sha256"]):
                    outcome["ok"]=true
                else:
                    outcome["message"]="Content checksum mismatch; deleted damaged data. Retry."
                    outcome["remove"]=true
    if not _should_stop():call_deferred("_finish_download_verification",outcome)

func _download_status(message:String)->void:
    if is_inside_tree() and loading:detail.text=message

func _finish_download_verification(outcome:Dictionary)->void:
    if download_verify_thread!=null:
        download_verify_thread.wait_to_finish()
        download_verify_thread=null
    if not is_inside_tree() or not loading or index>=packs.size():return
    if not bool(outcome.get("ok",false)):
        if bool(outcome.get("remove",false)):
            DirAccess.remove_absolute(ProjectSettings.globalize_path(current_part))
        _failed(str(outcome.get("message","Content validation failed. Retry.")))
        return
    var item:Dictionary=packs[index]
    var final_path:=_path(item)
    if FileAccess.file_exists(final_path):
        DirAccess.remove_absolute(ProjectSettings.globalize_path(final_path))
    if DirAccess.rename_absolute(ProjectSettings.globalize_path(current_part),ProjectSettings.globalize_path(final_path))!=OK:
        _failed("Could not install verified content file.")
        return
    _trust(item,final_path,int(item.get("size",0)),int(FileAccess.get_modified_time(final_path)))
    index+=1
    _next()

func _activate_packs()->void:
    detail.text="Mounting verified game content..."
    for item in packs:
        _checkpoint("mounting_"+str(item.get("id","unknown")))
        if not _verified(item):
            _failed("A required content pack is missing or damaged.")
            return
        if not ProjectSettings.load_resource_pack(ProjectSettings.globalize_path(_path(item)),false):
            _failed("Verified pack could not be mounted: "+str(item.get("id","unknown")))
            return
    progress.value=100.0
    _checkpoint("content_ready")
    queue_free()
    if ready_callback.is_valid():ready_callback.call_deferred()

func _failed(message:String)->void:
    loading=false
    set_process(false)
    detail.text=message
    action.text="Retry content download"
    action.show()
    push_warning("Content installer: "+message)
