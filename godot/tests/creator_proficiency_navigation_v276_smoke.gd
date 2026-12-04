extends SceneTree

const CREATOR = preload("res://creator_workshop.gd")
const RACIAL = preload("res://racial_rules.gd")
const PROFILE = preload("res://character_profile.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var creator: Control = CREATOR.new()
	root.add_child(creator)
	await process_frame
	creator.appearance["race"] = "Human"
	creator.appearance["subrace"] = ""
	creator._racial_choices = PROFILE.default_choices(RACIAL.profile("Human"))
	creator._select_page("Proficiencies")
	if not creator._page_menu.visible:
		_fail("Proficiency navigation menu hidden")
		return
	var categories: Array = []
	for button in creator._page_menu.get_child(0).get_children():
		categories.append(button.text)
	var found_class_skills := false
	for category in categories:
		if str(category).begins_with("Class Skills ("): found_class_skills = true
	if not found_class_skills:
		_fail("Class Skills missing from navigation")
		return
	creator.appearance["race"] = "Half-Elf"
	creator.appearance["subrace"] = ""
	creator._racial_choices = PROFILE.default_choices(RACIAL.profile("Half-Elf"))
	creator._select_page("Proficiencies")
	if creator._proficiency_category != "Additional Skills":
		_fail("Incomplete Half-Elf racial training not selected: " + creator._proficiency_category)
		return
	if not creator._page_menu.visible:
		_fail("Racial category navigation hidden")
		return
	creator._add_choice("skills", "Athletics")
	creator._add_choice("skills", "Perception")
	creator._select_page("Proficiencies")
	if creator._proficiency_category != "Languages":
		_fail("Half-Elf racial language should be next incomplete category")
		return
	var picker_found := false
	for node in creator.controls.get_children():
		if node is OptionButton: picker_found = true
	if not picker_found:
		_fail("Right-side category picker missing")
		return
	creator._selected_class = "Cleric"
	creator._class_skills = ["Insight", "Persuasion"]
	creator._racial_choices["skills"] = ["Insight", "Athletics"]
	creator._select_page("Proficiencies")
	if "Insight" in creator._class_skills:
		_fail("Racial skill duplicate left an uneditable class skill")
		return
	creator.appearance["race"] = "Dwarf"
	creator.appearance["subrace"] = "Hill Dwarf"
	creator._racial_choices = PROFILE.default_choices(RACIAL.profile("Dwarf", "Hill Dwarf"))
	creator._select_page("Proficiencies")
	if creator._proficiency_category != "Additional Tools":
		_fail("Dwarf's mandatory tool selection was not shown first")
		return
	var complete_half_elf := {"skills":["Athletics", "Perception"], "tools":[], "weapons":[], "abilities":["STR", "DEX"], "languages":["Draconic"]}
	if not PROFILE.choices_valid(RACIAL.profile("Half-Elf"), complete_half_elf):
		_fail("Complete Half-Elf choices fail original racial validation")
		return
	print("CREATOR_PROFICIENCY_NAV_V276_PASS")
	quit(0)

func _fail(reason: String) -> void:
	push_error(reason)
	quit(1)
