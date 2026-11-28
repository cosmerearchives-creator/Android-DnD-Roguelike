extends RefCounted
## Reusable interface vocabulary for the PSD-authored character creator.
## Subsequent inventory/pause UI may reuse these functions without copying UI art.
const HEADING_FONT:Font=preload("res://creator_ui/fonts/cinzel_decorative.ttf")
const LABEL_FONT:Font=preload("res://creator_ui/fonts/medievalsharp.ttf")
const GLYPH_SHADER:Shader=preload("res://creator_ui/gilded_glyph.gdshader")
const MAIN_GOLD:=Color("#c8a16a")
const SOFT_GOLD:=Color("#d9bd8b")
const HIGHLIGHT:=Color("#f2ce84")
const IRON_SHADOW:=Color("#1c110a")
const HIGHLIGHT_SHADOW:=Color("#5a341e")
static var _grain:ShaderMaterial

static func grain_material() -> ShaderMaterial:
    if _grain==null:
        _grain=ShaderMaterial.new()
        _grain.shader=GLYPH_SHADER
    return _grain

static func label(label:Label,px:int,role:String="body") -> void:
    var ornate:=role=="title" or role=="heading"
    label.add_theme_font_override("font",HEADING_FONT if ornate else LABEL_FONT)
    label.add_theme_font_size_override("font_size",px)
    label.add_theme_color_override("font_color",HIGHLIGHT if role=="title" else SOFT_GOLD)
    label.add_theme_color_override("font_outline_color",IRON_SHADOW)
    label.add_theme_color_override("font_shadow_color",Color(0.045,0.025,0.014,0.72))
    label.add_theme_constant_override("outline_size",2 if px>=20 else 1)
    label.add_theme_constant_override("shadow_offset_x",1)
    label.add_theme_constant_override("shadow_offset_y",2)
    label.add_theme_constant_override("shadow_outline_size",1)
    label.material=grain_material()
    label.clip_text=true

static func button(button:BaseButton,px:int=23,emphasize:bool=false) -> void:
    button.add_theme_font_override("font",LABEL_FONT)
    button.add_theme_font_size_override("font_size",px)
    button.add_theme_color_override("font_color",SOFT_GOLD)
    button.add_theme_color_override("font_hover_color",HIGHLIGHT)
    button.add_theme_color_override("font_pressed_color",HIGHLIGHT)
    button.add_theme_color_override("font_focus_color",HIGHLIGHT)
    button.add_theme_color_override("font_disabled_color",Color("#8d7964"))
    button.add_theme_color_override("font_outline_color",IRON_SHADOW)
    button.add_theme_constant_override("outline_size",2)
    if emphasize:
        button.add_theme_color_override("font_color",HIGHLIGHT)

static func style_tree(node:Node) -> void:
    for child in node.get_children():
        if child is Label:
            var l:Label=child
            var px:int=l.get_theme_font_size("font_size")
            label(l,px,"heading" if px>=28 else "body")
        elif child is BaseButton:
            var b:BaseButton=child
            button(b,b.get_theme_font_size("font_size"))
        style_tree(child)
