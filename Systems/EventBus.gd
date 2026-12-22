extends Node
## Global signal hub. Systems announce events here instead of calling each other directly.

signal link_written(link)            ## SeamLink became active
signal link_removed(link, reason: String)
signal link_rejected(reason: String) ## the player tried to write an invalid link
signal entity_transited(body: Node, link, kind: int)
signal ink_changed(used: int, maximum: int)
signal relation_type_changed(kind: int)
signal reading_changed(active: bool, budget_left: float)

signal player_health_changed(current: int, maximum: int)
signal player_died
signal player_footstep(position: Vector2)   ## the blind boss listens to these
signal player_landed(position: Vector2, speed: float)

signal brittle_broken(position: Vector2)
signal door_opened(door_id: String)
signal room_completed(room_id: String)
signal enemies_cleared

signal boss_health_changed(current: float, maximum: float)
signal boss_phase_changed(phase: int)
signal boss_defeated(boss_id: String)
signal boss_bar(boss_name: String, ratio: float)   ## a region guardian's gauge; ratio below 0 hides it

signal message(text: String, seconds: float)
signal item_collected(kind: String, title: String, text: String)
signal lectern_rested(position: Vector2)
signal coins_changed(total: int)
signal tools_changed                  ## a tool was found, equipped, used or refilled
signal vendor_near(near: bool)
signal lectern_near(lectern: Node)   ## the lectern the hero stands by, or null        ## the hero stands by the cartographer
