extends GridContainer
class_name EquipMenu

@export var button_glow: StyleBoxFlat
@export var glow_timer: Timer
@export var sound: PolyphonicMenuAudio
@export var weapons: WeaponCompendium
var min_glow_intensity: float = 0.34
var glow_intensity: float = min_glow_intensity
var max_glow_intensity: float = 0.44
var children: Array[Button]
var increasing_glow: int = 1
var player
@export var equipSlots: Menu
@export var state_machine: MenuStateMachine
@export var weapon_desc: Node
@export var qty_list: GridContainer
@export var labels: Control
@export var quick_weapon_icons: Control
@export var quick_relic_icons: Control
@export var qty_scroll: ScrollContainer
@export var artifact_panel: Container
@export var artifact_proc_label: RichTextLabelWithButtons
@export var show_item_stats: RichTextLabelWithButtons
@export var item_stats: ItemStats
var weapon_text: Label
var weapon_icon: TextureRect
var cur_selected_item = null
static var quick_weapons: Array = [null, null, null, null]
static var quick_relics: Array = [null, null, null, null]

func _ready() -> void:
	get_child(0).flat = true
	get_child(0)["theme_override_styles/focus"] = button_glow
	get_child(0).pressed.connect(self.on_button_pressed.bind(get_child(0)))
	get_child(0).focus_entered.connect(self.on_focused.bind(get_child(0)))
	WeaponWheel.quickWeaponSwap = quickWeaponSwap
	WeaponWheel.quickRelicSwap = quickRelicSwap
	CombineButtons.equipItem = equipItem
	item_stats.in_shop = false

func _process(delta: float) -> void:
	if weapon_desc:
		weapon_text = weapon_desc.get_child(1)
		weapon_icon = weapon_desc.get_child(0)
	if state_machine.current_state is InvEquip:
		glow_intensity = glow_intensity + 0.1*delta*increasing_glow
		if glow_intensity >= max_glow_intensity:
			increasing_glow = -1
		elif glow_intensity < min_glow_intensity:
			increasing_glow = 1
		if glow_timer.is_stopped():
			glow_timer.start()
		if Input.is_action_just_pressed("ui_cancel"):
			equipSlots.get_child(0).get_child(equipSlots.button_index).grab_focus()
			state_machine.current_state.accessed_menu = 0
	elif not glow_timer.is_stopped():
		glow_timer.stop()
		
	item_stats.can_open = equipSlots.menu.accessed_menu == 1 and cur_selected_item != null and Global.screen == Global.ScreenType.MENU
	show_item_stats.visible = item_stats.can_open
	if equipSlots.menu.accessed_menu == 1 and show_item_stats.visible:
		if item_stats.visible:
			show_item_stats.new_text = " " + tr("HIDE_ITEM_STATS_LABEL")
		else:
			show_item_stats.new_text = " " + tr("SHOW_ITEM_STATS_LABEL")
	
	
	changeQuickWeaponSlots()
	changeQuickRelicSlots()

	
#Equips the selected item by:
#Updating stats
#Updating the item ID of the current equip slot
#Updating the list by adjust the # of items held after swapping equipment
#Going back a layer in the menu
func on_button_pressed(button):
	if not Global.screen == Global.ScreenType.MENU:
		return
	
	sound.play_sound_effect_from_library("equip")
	var current_slot = getCurSlot()
	var equipped_slot_icon: TextureRect = equipSlots.get_child(0).get_child(equipSlots.button_index).get_child(0)
	var EQUIP_FLASH_DURATION: float = 0.2
	var equip_tween: Tween = get_tree().create_tween()
	equip_tween.set_parallel()
	equip_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)

	equipSlots.get_child(0).get_child(equipSlots.button_index).grab_focus()
	if equippingWeapon():
		updateProperties(getEquipFromInventory(button.get_index()-3))
	elif equippingRelic():
		turnOffRelic()
	updateNewStats(getEquipFromInventory(button.get_index()-3), getEquipFromCompendium(getCurSlot()-1, getCurCompendium()), ["STR", "CON", "INT", "RES", "SYN", "LCK", "ATK", "DEF"])
	updateStats(["ATK", "DEF", "STR", "CON", "INT", "RES", "SYN", "LCK"], labels.SubStatValues)
	updateWeaponSprite(getEquipFromInventory(button.get_index()-3))
	if button.get_index() == 0:
		if current_slot > 0:
			player.addItem(current_slot, getCurInventory())
		setCurSlot(0)
		equip_tween.tween_property(equipped_slot_icon, "modulate", Color.TRANSPARENT, EQUIP_FLASH_DURATION).from(Color.WHITE)
		equip_tween.tween_property(equipped_slot_icon, "scale", Vector2(2,2), EQUIP_FLASH_DURATION).from(Vector2.ONE)
		equip_tween.finished.connect(func(): equipped_slot_icon.texture = defaultIcon())
		#equipSlots.get_child(0).get_child(equipSlots.button_index).text = "--------"
	else:
		if current_slot > 0:
			player.addItem(current_slot, getCurInventory())
		setCurSlot(getCurInventory()[button.get_index()-3]["id"])
		player.removeItem(getCurSlot(), getCurInventory())
		equipped_slot_icon.texture = getCurCompendium()[getCurSlot()-1]["icon"]
		equip_tween.tween_property(equipped_slot_icon, "modulate", Color.WHITE, EQUIP_FLASH_DURATION).from(Color(3,3,3,1))
		equip_tween.tween_property(equipped_slot_icon, "scale", Vector2.ONE, EQUIP_FLASH_DURATION).from(Vector2(2,2))
		#equipSlots.get_child(0).get_child(equipSlots.button_index).text = getCurCompendium()[getCurSlot()-1][getCurItemProperty("name")]

	
	equipSlots.on_focused(equipSlots.get_child(0).get_child(equipSlots.button_index))
	equipSlots.menu.accessed_menu = 0
	
func equipItem(slot: String, item: Variant, compendium: Variant, inventory: Variant):
	var stats: HectorStats = Global.player.stats
	var slot_index: int = stats.EQUIPMENT_SLOTS.values().find(slot)
	var current_slot: int = stats.equipment[slot]
	if slot == stats.EQUIPMENT_SLOTS.WEAPON:
		updateProperties(item)
		updateWeaponSprite(item)
	elif slot == stats.EQUIPMENT_SLOTS.RELIC:
		turnOffRelic()
	updateNewStats(item, getEquipFromCompendium(stats.equipment[slot]-1, compendium), ["STR", "CON", "INT", "RES", "SYN", "LCK", "ATK", "DEF"])
	updateStats(["ATK", "DEF", "STR", "CON", "INT", "RES", "SYN", "LCK"], labels.SubStatValues)
	if item == null:
		if current_slot > 0:
			player.addItem(current_slot, inventory)
		stats.equipment[slot] = 0
		equipSlots.get_child(0).get_child(slot_index).get_child(0).texture = defaultIcon()
	else:
		if current_slot > 0:
			stats.addItem(stats.equipment[slot], inventory)
		stats.equipment[slot] = stats.getItemIndexInCompendium(item, compendium)
		player.removeItem(stats.equipment[slot], inventory)
		equipSlots.get_child(0).get_child(slot_index).get_child(0).texture = item.icon

#Retrieves information about the currently highlighted equipment piece
func on_focused(button):
	if button.get_index() > 0:
		cur_selected_item = getCurCompendium()[getCurInventory()[button.get_index()-3]["id"]-1]
		weapon_icon.texture = cur_selected_item["icon"]
		weapon_text.text = cur_selected_item[getCurItemProperty("description")]
	else:
		cur_selected_item = null
		weapon_icon.texture = load("res://assets/sprites/Items/InventoryIcons/Inventory_255.png")
		weapon_text.text = ""
	
	if button.get_index() % 2 == 0:
		item_stats.position.x = 465
	else:
		item_stats.position.x = 100
	item_stats.item = cur_selected_item
	
	if equipSlots.button_index == 1 and cur_selected_item != null:
		var stat_proc: HectorStats.Parameters = cur_selected_item["stat_proc"]
		var proc_rate: float = cur_selected_item["proc_factor"]
		artifact_panel.visible = stat_proc != HectorStats.Parameters.NONE
		if artifact_panel.visible:
			var rate: int = min(Global.player.stats.Stats[HectorStats.Parameters.keys()[stat_proc]] * proc_rate, 100)
			artifact_proc_label.text = "[right]Activation rate: " + str(rate) + "%[/right]"
	else:
		artifact_panel.visible = false
	
	if qty_list.size.y < size.y:
		qty_list.custom_minimum_size.y = size.y
	qty_scroll.scroll_vertical = get_parent().scroll_vertical
	var selectedEquip = getEquipFromInventory(button.get_index()-3)
	var currentEquip = getCurEquip()
		
	var subStats: Array[String] = ["ATK", "DEF", "STR", "CON", "INT", "RES", "SYN", "LCK"]
	compareStats(selectedEquip, currentEquip, subStats, labels.SubArrows, labels.NewSubStats)

	sound.play_sound_effect_from_library("cursor")
	

#Creates the equip list corresponding to the currently selected slot
func initList(list: Array[Dictionary]):
	for item in list:
		var button = InventoryButton.new()
		var qty_label = Label.new()
		var item_entry = getCurCompendium()[item["id"]-1]
		var item_quantity = item["quantity"]
		var item_icon = item_entry["icon"]
		var item_name = item_entry[getCurItemProperty("name")]
		const LARGE_TEXT_MULTIPLIER: float = 1.2
		const CUSTOM_MINIMUM_WIDTH_BEFORE_RESIZE: float = 122
		const CUSTOM_MINIMUM_WIDTH_AFTER_RESIZE: float = 162
		const QUANTITY_LABEL_MIN_WIDTH: float = 80
		qty_label.custom_minimum_size = Vector2(QUANTITY_LABEL_MIN_WIDTH, 0)
		qty_label.text = "x" + str(item_quantity)
		qty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		get_parent().scroll_vertical = 0
		qty_scroll.scroll_vertical = 0
		qty_list.add_child(qty_label)
		button.icon = item_icon
		button.text = item_name
		children.append(button)
		button["theme_override_styles/focus"] = button_glow
		button.pressed.connect(self.on_button_pressed.bind(button))
		button.focus_entered.connect(self.on_focused.bind(button))
		button.state_machine = state_machine
		button.desired_state = equipSlots.menu
		button.flat = true
		button.custom_minimum_size.x = CUSTOM_MINIMUM_WIDTH_BEFORE_RESIZE
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		add_child(button)
		button.fitTextInBox(LARGE_TEXT_MULTIPLIER)
		button.custom_minimum_size.x = CUSTOM_MINIMUM_WIDTH_AFTER_RESIZE



#Deletes the list and resets the labels
func updateList():
	for child in get_children():
		if child.get_name() != "Unequip" and child is InventoryButton:
			children.erase(child)
			child.queue_free()
	for child in qty_list.get_children():
		if child.get_index() > 0:
			child.queue_free()
	weapon_icon.texture = load("res://assets/sprites/Items/InventoryIcons/Inventory_255.png")
	weapon_text.text = ""
	artifact_panel.visible = false
	resetLabel(labels.SubArrows)
	resetLabel(labels.NewSubStats)

func _on_glow_timer_timeout() -> void:
	return
	#for child in children:
		#button_glow.bg_color = Color(glow_intensity, 0, 0)

#Retrieves data from the index-th element of a compendium
func getEquipFromCompendium(index: int, compendium):
	if index >= 0:
		return compendium[index]
	return null

#Retrieves data from the index-th element in the player's possessed items list
func getEquipFromInventory(index: int):
	if index >= 0 and index < getCurInventory().size():
		return getCurCompendium()[getCurInventory()[index]["id"]-1]
	return null

#Retrieves data about the currently equipped item
func getCurEquip():
	var slot = getCurSlot()
	if slot > 0:
		return getEquipFromCompendium(slot-1, getCurCompendium())
	return null

#Gets the id of item equipped in the slot corresponding to the type of currently opened list
func getCurSlot() -> int:
	var slots = ["weapon", "artifact", "relic", "head", "body", "legs", "acc1", "acc2"]
	var slot = slots[equipSlots.button_index]
	return player.equipment[slot]

#Empty icon
func defaultIcon():
	return load("res://assets/sprites/Items/InventoryIcons/Inventory_255.png")

#Applies the selected item ID to the player's corresponding equip slot
func setCurSlot(id: int):
	var slots = ["weapon", "artifact", "relic", "head", "body", "legs", "acc1", "acc2"]
	var slot = slots[equipSlots.button_index]
	if id >= 0:
		player.equipment[slot] = id

#Calculates and shows stat differences when selecting an item to equip
func compareStats(selectedEquip, currentEquip, stats: Array[String], arrowLabel: RichTextLabel, statLabel: RichTextLabel):
	var newStatLabel = "[right]"
	var newArrows = ""
	for stat in stats:
		if selectedEquip and currentEquip:
			player.Estimated[stat] = player.Bases[stat] + player.Boosts[stat] - currentEquip[stat] + selectedEquip[stat]
		elif selectedEquip:
			player.Estimated[stat] = player.Bases[stat] + player.Boosts[stat] + selectedEquip[stat]
		elif currentEquip:
			player.Estimated[stat] = player.Bases[stat] + player.Boosts[stat] - currentEquip[stat]
		else:
			player.Estimated[stat] = player.Bases[stat] + player.Boosts[stat]
			
		if player.Estimated[stat] > player.Stats[stat]:
			newStatLabel += "[color=#0070ff]" + str(player.Estimated[stat]) + "[/color]\n"
			newArrows += "[color=#0070ff]↗[/color]\n"
		elif player.Estimated[stat] < player.Stats[stat]:
			newStatLabel += "[color=#cd5c5c]" + str(player.Estimated[stat]) + "[/color]\n"
			newArrows += "[color=#cd5c5c]↘[/color]\n"
		else:
			newArrows += "\n"
			newStatLabel += "\n"
	arrowLabel.text = newArrows
	statLabel.text = newStatLabel + "[/right]"

#Updates the new stats
func updateNewStats(selectedWeapon, currentWeapon, stats: Array[String]):
	player = Global.player.stats
	
	for stat in stats:
		if selectedWeapon and currentWeapon:
			player.Boosts[stat] += selectedWeapon[stat] - currentWeapon[stat]
		elif selectedWeapon:
			player.Boosts[stat] += selectedWeapon[stat]
		elif currentWeapon:
			player.Boosts[stat] -= currentWeapon[stat]
		player.Stats[stat] = player.Bases[stat] + player.Boosts[stat]
	
	if (selectedWeapon == null and equipSlots.button_index == 0) or selectedWeapon is Weapon:
		Global.HUD.updateWeaponIconAndLight(selectedWeapon)

#Updates the labels showing the current stats, but does not update the stats themselves
func updateStats(stats: Array[String], label: Label):
	player = Global.player.stats
	label.text = ""
	for stat in stats:
		label.text += str(player.Stats[stat]) + "\n"

func resetLabel(label: Control):
	label.text = ""
	
func getCurCompendium():
	match equipSlots.button_index:
		0:
			return Global.player.stats.weapon_compendium
		1:
			return Global.player.stats.artifact_compendium
		2:
			return Global.player.stats.relic_compendium
		3:
			return Global.player.stats.headgear_compendium
		4:
			return Global.player.stats.body_compendium
		5:
			return Global.player.stats.legs_compendium
		6:
			return Global.player.stats.accessory_compendium
		7:
			return Global.player.stats.accessory_compendium
		_:
			return []

func getCurInventory() -> Array[Dictionary]:
	var lists = Global.player.stats
	match equipSlots.button_index:
		0:
			return lists.weapon_inventory
		1:
			return lists.artifact_inventory
		2:
			return lists.relic_inventory
		3:
			return lists.head_inventory
		4:
			return lists.body_inventory
		5:
			return lists.legs_inventory
		6:
			return lists.acc_inventory
		7:
			return lists.acc_inventory
		_:
			printerr("Inventory list " + equipSlots.button_index + " not found")
			return []

#Finds the prefix for the item properties
func getCurItemProperty(key: String) -> String:
	var prefixes = ["weapon_", "artifact_", "relic_", "headgear_", "body_", "legs_", "accessory_", "accessory_"]
	return prefixes[equipSlots.button_index] + key

#Updates the weapon scene to the new weapon one
func updateWeaponSprite(weapon, ignore_button_index: bool = false) -> void:
	if (equipSlots.button_index == 0 or ignore_button_index) and weapon is not Weapon:
		Global.player.sprite.removeWeapon()
		return
	if weapon is not Weapon:
		return
	if not weapon.sprite:
		Global.player.sprite.removeWeapon()
	Global.player.sprite.changeWeapon(weapon.sprite)

#Updates if Hector can jump cancel or crouch attack with the new weapon 
func updateProperties(weapon):
	if weapon is Weapon:
		Global.player.can_jump_cancel = weapon.jump_cancel
		Global.player.can_crouch_attack = weapon.crouch_attack
	elif weapon == null:
		Global.player.can_jump_cancel = true
		Global.player.can_crouch_attack = true

#Checks if the player is equipping a weapon
func equippingWeapon() -> bool:
	return equipSlots.button_index == 0

#Checks if the player is equipping a relic
func equippingRelic() -> bool:
	return equipSlots.button_index == 2

#Turns off the current relic in case the player is changing it
func turnOffRelic() -> void:
	Global.player.enabled_magic = false
	Global.player.aura.visible = false
	Global.player.relic_sounds.stop()

#Used by the WeaponWheel node: allows to quickly swap between four different weapons
func quickWeaponSwap(weapon_position: int) -> void:
	if Global.player == null:
		return
		
	var weapon_compendium: Array[Weapon] = determineWeaponCompendium()
	
	var new_wpn = quick_weapons[weapon_position]
	player = Global.player.stats
	var current_weapon_id = player.equipment["weapon"]
	var old_weapon = getEquipFromCompendium(current_weapon_id-1, weapon_compendium)
	
	if new_wpn != old_weapon:
		Global.player.disableCharge()
	
	updateProperties(quick_weapons[weapon_position])
	updateNewStats(quick_weapons[weapon_position], old_weapon, ["STR", "CON", "INT", "RES", "SYN", "LCK", "ATK", "DEF"])
	#updateStats(["ATK", "DEF", "STR", "CON", "INT", "RES", "SYN", "LCK"], labels.SubStatValues)
	updateWeaponSprite(quick_weapons[weapon_position], true)
	if quick_weapons[weapon_position] != null:
		if current_weapon_id > 0:
			player.addItem(current_weapon_id, player.weapon_inventory)
		player.removeItem(player.getItemIndexInCompendium(quick_weapons[weapon_position], weapon_compendium), player.weapon_inventory)
		player.equipment["weapon"] = player.getItemIndexInCompendium(quick_weapons[weapon_position], weapon_compendium)
		equipSlots.get_child(0).get_child(0).get_child(0).texture = quick_weapons[weapon_position].icon
	else:
		if current_weapon_id > 0:
			player.addItem(current_weapon_id, player.weapon_inventory)
		player.equipment["weapon"] = 0
		equipSlots.get_child(0).get_child(0).get_child(0).texture = defaultIcon()

#Used by the WeaponWheel node: allows to quickly swap between four different relics
func quickRelicSwap(relic_position: int) -> void:
	if Global.player == null:
		return

	player = Global.player.stats
	var relic_compendium: Array[Relic] = player.relic_compendium
	
	var new_relic = quick_relics[relic_position]
	var current_relic_id = player.equipment[player.EQUIPMENT_SLOTS.RELIC]
	
	
	if quick_relics[relic_position] != null:
		if current_relic_id > 0:
			player.addItem(current_relic_id, player.relic_inventory)
		player.removeItem(player.getItemIndexInCompendium(quick_relics[relic_position], relic_compendium), player.relic_inventory)
		player.equipment[player.EQUIPMENT_SLOTS.RELIC] = player.getItemIndexInCompendium(quick_relics[relic_position], relic_compendium)
		if player.equipment[player.EQUIPMENT_SLOTS.RELIC] != current_relic_id:
			turnOffRelic()
		equipSlots.get_child(0).get_child(2).get_child(0).texture = quick_relics[relic_position].icon
	else:
		if current_relic_id > 0:
			player.addItem(current_relic_id, player.relic_inventory)
		player.equipment[player.EQUIPMENT_SLOTS.RELIC] = 0
		turnOffRelic()
		equipSlots.get_child(0).get_child(2).get_child(0).texture = defaultIcon()


# Used when saving data
static func serializeQuickWeapons() -> Array[int]:
	var serialized_weapons: Array[int] = [0,0,0,0]
	for i in range(0, quick_weapons.size()):
		if quick_weapons[i] != null:
			serialized_weapons[i] = Global.player.stats.getItemIndexInCompendium(quick_weapons[i], Global.player.stats.weapon_compendium)
	return serialized_weapons
	
# Used when saving data
static func serializeQuickRelics() -> Array[int]:
	var serialized_relics: Array[int] = [0,0,0,0]
	for i in range(0, quick_relics.size()):
		if quick_relics[i] != null:
			serialized_relics[i] = Global.player.stats.getItemIndexInCompendium(quick_relics[i], Global.player.stats.relic_compendium)
	return serialized_relics

# Used when loading data
static func deserializeQuickWeapons(serialized_weapons: Array[int]) -> void:
	var compendium: Array[Weapon]
	
	if Game.get_singleton().update_player_compendium:
		compendium = Game.get_singleton().weapon_compendium
	else:
		compendium = Global.player.stats.weapon_compendium
	
	for i in range(0, quick_weapons.size()):
		if serialized_weapons[i] > 0:
			quick_weapons[i] = compendium[serialized_weapons[i]-1]
		else:
			quick_weapons[i] = null

# Used when loading data
static func deserializeQuickRelics(serialized_relics: Array[int]) -> void:
	var compendium: Array[Relic]
	
	if Game.get_singleton().update_player_compendium:
		compendium = Game.get_singleton().relic_compendium
	else:
		compendium = Global.player.stats.relic_compendium
	
	for i in range(0, quick_relics.size()):
		if serialized_relics[i] > 0:
			quick_relics[i] = compendium[serialized_relics[i]-1]
		else:
			quick_relics[i] = null

# Determines if it should search weapons from Game or HectorStats
static func determineWeaponCompendium() -> Array[Weapon]:
	if Game.get_singleton().update_player_compendium:
		return Game.get_singleton().weapon_compendium
	else:
		return Global.player.stats.weapon_compendium

# Handles logic to equip or unequip weapons in the quick slots
func changeQuickRelicSlots() -> void:
	quick_relic_icons.get_parent().visible = equipSlots.button_index == 2
	if equipSlots.button_index == 2 and equipSlots.menu.accessed_menu == 1 and state_machine.current_state is InvEquip:
		const RSTICK_ACTIONS: Array[String] = ["rstick_up", "next_skill", "rstick_down", "previous_skill"]
		for i in range(0, RSTICK_ACTIONS.size()):
			if Input.is_action_just_pressed(RSTICK_ACTIONS[i]):
				if quick_relics[i] != cur_selected_item and cur_selected_item != null:
					quick_relics[i] = cur_selected_item
					quick_relic_icons.get_child(i).texture = cur_selected_item.icon
				else:
					quick_relics[i] = null
					quick_relic_icons.get_child(i).texture = null
				sound.play_sound_effect_from_library("confirm")
				break
	elif equipSlots.button_index == 2 and equipSlots.menu.accessed_menu == 0 and state_machine.current_state is InvEquip:
		const RSTICK_ACTIONS: Array[String] = ["rstick_up", "next_skill", "rstick_down", "previous_skill"]
		for i in range(0, RSTICK_ACTIONS.size()):
			if Input.is_action_just_pressed(RSTICK_ACTIONS[i]):
				var cur_relic: Relic = null
				if Global.player.stats.equipment[HectorStats.EQUIPMENT_SLOTS.RELIC] > 0:
					cur_relic = Global.player.stats.relic_compendium[Global.player.stats.equipment[HectorStats.EQUIPMENT_SLOTS.RELIC]-1]

				if quick_relics[i] != cur_relic and cur_relic != null:
					quick_relics[i] = cur_relic
					quick_relic_icons.get_child(i).texture = cur_relic.icon
				else:
					quick_relics[i] = null
					quick_relic_icons.get_child(i).texture = null
				sound.play_sound_effect_from_library("confirm")
				break
				
# Handles logic to equip or unequip weapons in the quick slots
func changeQuickWeaponSlots() -> void:
	quick_weapon_icons.get_parent().visible = equipSlots.button_index == 0
	if equipSlots.button_index == 0 and equipSlots.menu.accessed_menu == 1 and state_machine.current_state is InvEquip:
		const RSTICK_ACTIONS: Array[String] = ["rstick_up", "next_skill", "rstick_down", "previous_skill"]
		for i in range(0, RSTICK_ACTIONS.size()):
			if Input.is_action_just_pressed(RSTICK_ACTIONS[i]):
				if quick_weapons[i] != cur_selected_item and cur_selected_item != null:
					quick_weapons[i] = cur_selected_item
					quick_weapon_icons.get_child(i).texture = cur_selected_item.icon
				else:
					quick_weapons[i] = null
					quick_weapon_icons.get_child(i).texture = null
				sound.play_sound_effect_from_library("confirm")
				break
	elif equipSlots.button_index == 0 and equipSlots.menu.accessed_menu == 0 and state_machine.current_state is InvEquip:
		const RSTICK_ACTIONS: Array[String] = ["rstick_up", "next_skill", "rstick_down", "previous_skill"]
		for i in range(0, RSTICK_ACTIONS.size()):
			if Input.is_action_just_pressed(RSTICK_ACTIONS[i]):
				var cur_weapon: Weapon = null
				if Global.player.stats.equipment[HectorStats.EQUIPMENT_SLOTS.WEAPON] > 0:
					cur_weapon = Global.player.stats.weapon_compendium[Global.player.stats.equipment[HectorStats.EQUIPMENT_SLOTS.WEAPON]-1]

				if quick_weapons[i] != cur_weapon and cur_weapon != null:
					quick_weapons[i] = cur_weapon
					quick_weapon_icons.get_child(i).texture = cur_weapon.icon
				else:
					quick_weapons[i] = null
					quick_weapon_icons.get_child(i).texture = null
				sound.play_sound_effect_from_library("confirm")
				break
