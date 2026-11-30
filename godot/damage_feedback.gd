extends ColorRect
## Directional red screen-edge feedback and compact procedural placeholder impact sound.
## Replace hit_stream with a user-approved AudioStream when one is selected on PC.
const FADE_SECONDS := 0.42
var edges := Vector4.ZERO
var hit_stream:AudioStream
var audio:AudioStreamPlayer

func _ready()->void:
    name="DirectionalDamageFeedback"
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter=Control.MOUSE_FILTER_IGNORE
    color=Color.WHITE
    var mat:=ShaderMaterial.new()
    var shader:=Shader.new()
    shader.code="""
shader_type canvas_item;
uniform vec4 hit_edges = vec4(0.0);
void fragment() {
    float left = hit_edges.x * pow(1.0 - UV.x, 11.0);
    float top = hit_edges.y * pow(1.0 - UV.y, 11.0);
    float right = hit_edges.z * pow(UV.x, 11.0);
    float bottom = hit_edges.w * pow(UV.y, 11.0);
    float strength = clamp(max(max(left, top), max(right, bottom)), 0.0, 0.8);
    COLOR = vec4(0.9, 0.015, 0.015, strength);
}
"""
    mat.shader=shader
    material=mat
    audio=AudioStreamPlayer.new()
    audio.name="PlayerHitAudio"
    add_child(audio)
    hit_stream=_procedural_placeholder()
    var approved_path:="res://player_hit.wav"
    if ResourceLoader.exists(approved_path):
        var approved:Resource=load(approved_path)
        if approved is AudioStream:hit_stream=approved
    audio.stream=hit_stream

func _procedural_placeholder()->AudioStreamWAV:
    # Short, non-asset, low-impact placeholder; actual effect selected on computer.
    var wav:=AudioStreamWAV.new()
    wav.format=AudioStreamWAV.FORMAT_16_BITS
    wav.mix_rate=22050
    wav.stereo=false
    var total:=3307 # 150 ms at 22.05 kHz
    var bytes:=PackedByteArray()
    bytes.resize(total*2)
    var rng:=RandomNumberGenerator.new()
    rng.seed=243
    for i in total:
        var t:=float(i)/22050.0
        var envelope:=pow(maxf(0.0,1.0-t/0.15),2.5)
        var sine:=sin(TAU*(95.0*t-70.0*t*t))
        var noise:=rng.randf_range(-1.0,1.0)
        var sample:=clampi(roundi((sine*0.68+noise*0.20)*envelope*0.48*32767.0),-32768,32767)
        bytes.encode_s16(i*2,sample)
    wav.data=bytes
    return wav

func indicate(attacker:Vector3,hero:Vector3,view:Basis)->void:
    var delta:Vector3=attacker-hero
    delta.y=0.0
    if delta.length_squared()<=0.001:
        edges=Vector4(0.75,0.75,0.75,0.75)
    else:
        var local:Vector3=view.inverse()*delta.normalized()
        var direction:=Vector2(local.x,-local.z).normalized()
        # x = screen-right, y = top-of-screen; diagonals illuminate both sides.
        edges.x=maxf(edges.x,maxf(0.0,-direction.x))
        edges.y=maxf(edges.y,maxf(0.0,direction.y))
        edges.z=maxf(edges.z,maxf(0.0,direction.x))
        edges.w=maxf(edges.w,maxf(0.0,-direction.y))
    (material as ShaderMaterial).set_shader_parameter("hit_edges",edges)
    if is_instance_valid(audio):
        audio.stop()
        audio.play()

func _process(delta:float)->void:
    if edges.length_squared()<=0.0001:return
    var shrink:=clampf(delta/FADE_SECONDS,0.0,1.0)
    edges=Vector4(maxf(0.0,edges.x-shrink),maxf(0.0,edges.y-shrink),maxf(0.0,edges.z-shrink),maxf(0.0,edges.w-shrink))
    (material as ShaderMaterial).set_shader_parameter("hit_edges",edges)
