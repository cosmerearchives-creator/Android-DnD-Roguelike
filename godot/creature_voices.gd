extends RefCounted
## The sound each kind of creature makes when it notices you, and the groans of a hurt
## guard. Made in code like combat_sound.gd (no audio files): a rough "throat" tone is
## pushed through two mouth resonances, and bony, woody or insect creatures are built
## from short clicks instead.
const RATE:=22050
## calls: [seconds, pitch start, pitch middle, pitch end, mouth 1, mouth 2, roughness, breath, loudness, gap after]
## clicks: [seconds, clicks per second at the start, at the end, click pitch low, click pitch high, ring]
const VOICES:={
	"Kobold":{"calls":[[0.13,520,820,560,950,2300,0.15,0.12,0.8,0.05],[0.11,560,860,600,950,2300,0.15,0.12,0.8,0.05],[0.22,600,980,470,1050,2500,0.25,0.15,1.0,0.0]]},
	"Goblin Warrior":{"calls":[[0.16,250,330,270,650,1900,0.35,0.2,0.8,0.05],[0.40,280,390,190,820,1700,0.5,0.25,1.0,0.0]]},
	"Hobgoblin":{"calls":[[0.18,120,150,120,560,1050,0.5,0.25,0.8,0.06],[0.50,130,185,90,700,1150,0.6,0.3,1.0,0.0]]},
	"Axe Ogre":{"calls":[[1.05,70,112,52,520,900,0.85,0.4,1.0,0.0]]},
	"Boulder Ogre":{"calls":[[0.35,58,66,55,380,700,0.8,0.35,0.7,0.1],[1.05,60,88,42,460,760,0.9,0.4,1.0,0.0]]},
	"Skeleton Archer":{"clicks":[[0.75,16,30,900,2000,55]],"calls":[[0.55,95,80,60,300,2600,0.2,0.9,0.35,0.0]]},
	"Fire Beetle":{"clicks":[[0.30,34,46,2600,4300,90],[0.45,44,30,2400,4600,90]]},
	"Twig Blight":{"clicks":[[0.80,14,55,480,1300,40]]},
	"Wolf":{"calls":[[0.70,82,96,90,420,950,0.95,0.35,0.7,0.02],[0.20,330,360,170,700,1400,0.5,0.3,1.0,0.0]]},
	"Hostile Adventurer":{"calls":[[0.34,165,215,145,560,1800,0.15,0.12,1.0,0.0]]},
	"Groan":{"calls":[[0.85,118,128,84,430,950,0.25,0.3,0.8,0.12],[0.45,104,108,78,400,900,0.2,0.4,0.6,0.0]]}}
static var _cache:Dictionary={}
static var _tasks:Dictionary={}
static var _lock:=Mutex.new()

static func voice_for(kind:String)->String:
	if VOICES.has(kind):return kind
	if kind.contains("Ogre"):return "Axe Ogre"
	if kind.contains("Goblin"):return "Goblin Warrior"
	if kind.contains("Skeleton"):return "Skeleton Archer"
	return "Hostile Adventurer"

## Builds a creature's sound on another thread, so nothing stutters when it is first heard.
static func prepare(kind:String)->void:
	var name:=voice_for(kind)
	if _cache.has(name) or _tasks.has(name):return
	_tasks[name]=WorkerThreadPool.add_task(_build.bind(name))

static func _build(name:String)->void:
	var made:=_render(name)
	_lock.lock()
	_cache[name]=made
	_lock.unlock()

static func stream(kind:String)->AudioStreamWAV:
	var name:=voice_for(kind)
	if _tasks.has(name):
		WorkerThreadPool.wait_for_task_completion(int(_tasks[name]))
		_tasks.erase(name)
	if not _cache.has(name):_build(name)
	return _cache[name]

static func _render(name:String)->AudioStreamWAV:
	var spec:Dictionary=VOICES[name]
	var rng:=RandomNumberGenerator.new()
	rng.seed=hash(name)
	var length:=0.0
	var at:=0.0
	for call in spec.get("calls",[]):at+=float(call[0])+float(call[9])
	length=at
	at=0.0
	for run in spec.get("clicks",[]):at+=float(run[0])+0.06
	length=maxf(length,at)+0.12
	var data:=PackedFloat32Array()
	data.resize(int(length*RATE))
	var start:=0
	for call in spec.get("calls",[]):
		_call(data,start,call,rng)
		start+=int((float(call[0])+float(call[9]))*RATE)
	start=0
	for run in spec.get("clicks",[]):
		_clicks(data,start,run,rng)
		start+=int((float(run[0])+0.06)*RATE)
	var peak:=0.0001
	for value in data:peak=maxf(peak,absf(value))
	var bytes:=PackedByteArray()
	bytes.resize(data.size()*2)
	for i in data.size():bytes.encode_s16(i*2,roundi(data[i]/peak*0.88*32767.0))
	var wav:=AudioStreamWAV.new()
	wav.format=AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate=RATE
	wav.data=bytes
	return wav

static func _call(data:PackedFloat32Array,start:int,call:Array,rng:RandomNumberGenerator)->void:
	var count:=int(float(call[0])*RATE)
	var phase:=0.0
	var wobble:=1.0
	var rough:=float(call[6])
	var breath:=float(call[7])
	# Two resonators (the shape of the mouth).
	var r:=0.965
	var a1:=2.0*r*cos(TAU*float(call[4])/RATE)
	var a2:=2.0*r*cos(TAU*float(call[5])/RATE)
	var rr:=r*r
	var x1:=0.0
	var x2:=0.0
	var y1:=0.0
	var y2:=0.0
	for i in count:
		var t:=float(i)/count
		var pitch:float=lerpf(float(call[1]),float(call[2]),t*2.0) if t<0.5 else lerpf(float(call[2]),float(call[3]),t*2.0-1.0)
		if i%90==0:wobble=1.0+rng.randf_range(-0.09,0.09)*rough
		phase+=pitch*wobble/RATE
		var cycle:=phase-floorf(phase)
		# Growling drops every other pulse of the throat.
		var pulse:float=(1.0-2.0*cycle)*(1.0-rough*0.65*(1.0 if int(phase)%2==0 else 0.0))
		var source:float=pulse*(1.0-breath)+rng.randf_range(-1.0,1.0)*breath
		var first:=source+a1*x1-rr*x2
		x2=x1
		x1=first
		var second:=source+a2*y1-rr*y2
		y2=y1
		y1=second
		var envelope:=minf(1.0,t/0.08)*minf(1.0,(1.0-t)/0.35)
		data[start+i]+=(first+second*0.45+source*2.0)*envelope*float(call[8])

static func _clicks(data:PackedFloat32Array,start:int,run:Array,rng:RandomNumberGenerator)->void:
	var total:=float(run[0])
	var at:=0.0
	while at<total:
		var t:=at/total
		var pitch:=rng.randf_range(float(run[3]),float(run[4]))
		var loud:=rng.randf_range(0.45,1.0)*minf(1.0,(1.0-t)*3.0+0.2)*14.0
		var first:=start+int(at*RATE)
		for i in int(0.05*RATE):
			if first+i>=data.size():break
			var s:=float(i)/RATE
			data[first+i]+=(sin(TAU*pitch*s)+0.5*sin(TAU*pitch*1.71*s)+rng.randf_range(-0.5,0.5)*exp(-s*400.0))*exp(-s*float(run[5])*3.0)*loud
		at+=rng.randf_range(0.75,1.25)/lerpf(float(run[1]),float(run[2]),t)
