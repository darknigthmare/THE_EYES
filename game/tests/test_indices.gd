extends "res://tests/test_inspection_hall.gd"
## Approved schedules, physical thresholds, passengers and an aimed early
## shift. Locations are staged here. test_inspection_routes drives real feet.
const Cycle = preload("res://scripts/index_cycle.gd")
const Lobby = preload("res://scripts/observance_rules.gd")
const Gates = preload("res://scripts/index_gates.gd")
var works: Gates
var r: Rules
var checks := 0


func _rules() -> void:
	for seed_value in [1,2,70,271126,400003,999999]:
		cases += 1
		var m := Rules.new()
		m.configure("labyrinth",seed_value)
		for row in 3:
			var start := m.cycle.plan
			for turn in 4:
				var active := m.cycle.plan
				var available := 0
				for lane in 3:
					var item: Dictionary = m.stations()[lane]
					_check(item.lit==m.cycle.admits(lane) and item.lit!=item.danger,"only approved crossings")
					_check(item.lit!=m.segments()[lane].danger,"floor follows schedule")
					available += int(item.lit)
				_check(available==(2 if active==3 else 1),"at least one passage")
				_check(Cycle.LEGENDS[m.cycle.next()] in m.hint(),"forecast")
				m.step(5.999,Rules.SPAWN,false,0.,false)
				_check(m.cycle.plan==active,"no early tick")
				m.step(.001,Rules.SPAWN,false,0.,false)
				_check(m.cycle.plan==(active+1)%4,"one shift")
			_check(m.cycle.plan==start,"repeatable")
			var lane: int = Cycle.PRIMARY[start]
			var far: Vector3 = m.stations()[lane].position
			m.step(.1,far+Vector3.BACK*1.2,false,0.,false)
			_check(not m._passed,"waiting south is no crossing")
			m.step(.1,far+Vector3.UP,false,0.,false)
			_check(not m._passed,"must land in threshold")
			m.step(.1,far,false,0.,false)
			m.step(16.,far+Vector3.FORWARD*3,false,0.,false)
			_check(m._passed and m.cycle.plan==start and not m.early_shift(),"accepted crossing holds under pressure")
			m.interact(3)
			_check(m.stage==row+1,"one stamp")
		m.interact(0)
		_check(m.completed,"exit after three stamps")
	var timer := Cycle.new()
	_check(timer.tick(28.)==3 and timer.plan==0 and timer.left==2.,"long step skips old bells")
	_check(not timer.accelerate(),"never shorten a published warning")
	timer.tick(2.)
	_check(timer.accelerate() and timer.left==Cycle.NOTICE,"one early warning")
	timer.start(0)
	_check(not timer.accelerate(),"operator switch cannot refund the early command")


func _live_room(count: int, eye := false) -> bool:
	var custom := Lobby.preset("custom",271126)
	custom.count = count
	custom.eye = "human" if eye else "ai"
	custom.recovery = "final" if eye or count==1 else "rescue"
	custom.contract = "archive"
	custom.trials = ["labyrinth","chains","gauntlet"]
	var message: String = game.start_observance(custom,"Keeper",false)
	_check(message.is_empty(),message)
	if not message.is_empty():
		return false
	for actor in game.actors:
		actor.set_physics_process(false)
	game.director.step(25.)
	game.socket_warning_left = 0.
	await physics_frame
	await physics_frame
	r = game.hall.rules
	works = game.hall.works
	_check(works!=null and r.trial_id=="labyrinth" and game.actors.size()==count,"archive selected")
	return works!=null


func _path_from(pocket: Vector3, goal: Vector3) -> void:
	var from: Vector3 = game.hall.to_global(pocket)
	var to: Vector3 = game.hall.to_global(goal)
	var path: PackedVector2Array = game._path(from,to)
	_check(not path.is_empty() and path[-1].distance_to(Vector2(to.x,to.z))<1.6,"route from "+str(pocket)+" to "+str(goal))
	checks += 1


func _layout(count: int) -> void:
	cases += 1
	if not await _live_room(count):
		return
	var nav: AStarGrid2D = game.navigation
	_check(nav==works.grid and works.leaves.size()==9,"all shutters installed")
	for row in 3:
		r.stage = row
		r._reset_section()
		for plan in 4:
			r.cycle.start(plan)
			works.sync(1.)
			await physics_frame
			for lane in 3:
				var local := r._lane(lane,r._z())
				var centre: Vector3 = game.hall.to_global(local)
				var passable := r.cycle.admits(lane)
				var free: bool = game.has_sight(centre+Vector3(0,1.58,2),centre+Vector3(0,1.58,-2))
				_check(free==passable,"sight agrees with current opening")
				_check(nav.is_point_solid(Vector2i(roundi(centre.x),roundi(centre.z)))!=passable,"routing gate")
				_check(game.hall.cover.has(works._footprint(row*3+lane))!=passable,"same footprint on map")
				_check(works.notices[(row*3+lane)*2].text.contains("OPEN")==passable,"letters")
				for z in [10.,4.,-4.,-10.]:
					var pocket := Vector3(local.x,0,z)
					_path_from(pocket,r.stations()[3].position)
					_path_from(pocket,Vector3(0,0,-13))
			for sign_text in works.forecasts+works.notices:
				var width := 0.
				for line in sign_text.text.split("\n"):
					width = maxf(width,sign_text.font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,sign_text.font_size).x*sign_text.pixel_size)
				_check(width<(2.15 if sign_text in works.forecasts else 2.85),"engraving fits "+sign_text.text)
	_check(game.actors[0].health==100.,"no movement or injury for topology checks")
	game._return_to_menu()


func _interlock() -> void:
	cases += 1
	if not await _live_room(7):
		return
	var companion: EyesSurvivor = game.actors[1]
	var home := companion.global_position
	for row in 3:
		r.stage = row
		r._reset_section()
		for lane in 3:
			var id := 3*row+lane
			var leaf := works.leaves[id]
			r.cycle.start(lane)
			works.sync(1.)
			_check(absf(leaf.position.y-works.LIFT)<.000001,"fully open")
			var point: Vector3 = game.hall.to_global(r._lane(lane,r._z()))
			companion.global_position = point
			r.cycle.start((lane+1)%3)
			works.sync(3.)
			await physics_frame
			_check(absf(leaf.position.y-works.LIFT)<.000001 and works.stopped[id]==1,"occupied: safety catch")
			_check(companion.global_position==point and companion.health==100.,"never push or crush")
			_check(not r.cycle.admits(lane) and not r._passed,"a safety release is not a solution")
			companion.global_position = home
			works.sync(.14)
			_check(leaf.position.y<works.LIFT and leaf.position.y>works.CLEARANCE,"motion starts after clearance")
			companion.global_position = point
			works.sync(.23)
			_check(absf(leaf.position.y-works.LIFT)<.000001,"reverse on late entry")
			companion.global_position = home
			works.sync(1.)
			_check(leaf.position.y==0. and works.stopped[id]==0,"close after everyone leaves")
			companion.global_position = point+Vector3.BACK*.73
			works.sync(.2)
			_check(leaf.position.y==0.,"approaching a closed door does not open it")
			companion.global_position = home
	game._return_to_menu()


func _target() -> Vector3:
	for socket in [2,3,1,0]:
		game._set_socket(socket,true)
		for dx in [-6.,0.,6.]:
			for dz in [1.,2.,-1.,-2.]:
				var point: Vector3 = game.hall.to_global(Vector3(dx,0,r._z()+dz))
				var ray: Vector3 = point-game.socket_points[socket]
				game.eye_yaw = atan2(-ray.x,-ray.z)
				game.eye_pitch = atan2(ray.y,Vector2(ray.x,ray.z).length())
				game._update_eye_rotation()
				var hit: Dictionary = game._aimed_floor()
				if not hit.is_empty() and game.powers.preview("blackout",hit.position)=="early":
					return hit.position
	return Vector3.INF


func _interference() -> void:
	cases += 1
	if not await _live_room(5,true):
		return
	var at := _target()
	_check(at.is_finite(),"actual socket sees an approach")
	if at.is_finite():
		var p = game.powers
		var d: TrialDirector = game.director
		var before := d.energy
		var plan := r.cycle.plan
		_check(p.issue("blackout",at),"floor command accepted")
		_check(d.energy==before-30. and d.cooldowns.blackout>0. and p.warned==Cycle.NOTICE,"one cost and shared notice")
		_check(r.cycle.urgent and r.cycle.advanced and r.cycle.left==p.warned,"warning tied to actual row")
		r.step(Cycle.NOTICE-.01,Rules.SPAWN,false,0.,false)
		_check(r.cycle.plan==plan,"no early shift")
		r.step(.02,Rules.SPAWN,false,0.,false)
		_check(r.cycle.plan==(plan+1)%4 and not r.cycle.urgent,"one announced shift")
		r.hand_over()
		_check(not p.near_index(at) and not r.early_shift(),"no repeated shortcut")
	game._return_to_menu()


func _run() -> void:
	_rules()
	game = MAIN_SCENE.instantiate()
	root.add_child(game)
	await process_frame
	await physics_frame
	game.qa_capture = "fixture"
	game.qa_done = true
	game.ui.settings.audio = false
	game.set_physics_process(false)
	await _layout(1)
	await _layout(7)
	await _interlock()
	await _interference()
	game.soundscape.stop_all()
	game.queue_free()
	await process_frame
	await process_frame
	print("Intake: %d cases, %d paths, %d checks, %d failures"%[cases,checks,assertions,failures])
	quit(1 if failures>0 else 0)
