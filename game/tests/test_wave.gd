extends "res://tests/workshop_scene.gd"
const W = preload("res://scripts/acoustic_wave.gd")
const Works = preload("res://scripts/sound_gallery.gd")


func _shelter() -> void:
	cases += 1
	var r := Rules.new()
	for seed_value in range(1,81):
		r.configure("glass",seed_value)
		var w := r.wave
		r.step(5.,Rules.SPAWN,false,0.,false)
		_check(r.errors==0 and w.miss==0 and not w.active,"harmless teaching wave")
		for row in 3:
			var i := w.home[row]
			var at := W.station(row,i)
			_check(w.shelter(at,true) and w.shelter(at,false)==(row!=1),"shield has a heel and a lip")
			_check(not w.shelter(at+Vector3.RIGHT*1.41,true) and not w.shelter(at+Vector3.FORWARD*1.22,true),"no protection through the back or outside a wing")
			_check(not w.shelter(w.screen(),true) and not w.shelter(at+Vector3.UP*.44,true),"wire and jumping offer no protection")
			w.order(r,"west" if seed_value%2 else "east")
			w.order(r,"reflect")
			r.interact(i)
			var delay := 3.4 if seed_value%2 else 4.6
			_check(is_equal_approx(r._remaining,delay) and w.echo,"bounded emitter adjustment")
			r.step(delay*.79,at,true,0.,false)
			var left := r._remaining
			r.hand_over()
			_check(r.stage==row and w.active and is_equal_approx(left,r._remaining),"false edge and replacement do not resolve a pulse")
			r.step(left+.01,at,true,0.,false)
			_check(r.stage==row+1 and not w.active and w.side==0 and not w.echo,"true edge arrives")
		_check(not r.completed and not w.off and r.stations()[0].label=="EMITTER","last shutter does not stop power")
		r.interact(0)
		r.step(95.,Rules.SPAWN,false,6.,false)
		_check(r.completed and w.off and r.errors==0,"permanent switch")
	r.configure("glass",17)
	r.step(W.WINDOW+.2,Rules.SPAWN,false,0.,false)
	_check(r.errors==1 and r.stage==0 and r.wave.time==W.WINDOW,"service bell resets time only")


func _service() -> void:
	cases += 1
	await _start("glass")
	var h = game.hall
	var r: Rules = h.rules
	var w := r.wave
	var works: Works = h.works
	var i := w.home[0]
	_place(W.station(0,i))
	h.interact()
	h.advance(4.01)
	_check(r.stage==1 and works.fronts[0].visible,"reach service shutter")
	i = w.home[1]
	var at := W.station(1,i)
	_place(at)
	var top: Vector3 = h.to_global(at+Vector3.UP*1.55)
	await physics_frame
	_check(game.has_sight(top,top+Vector3.FORWARD*2.),"open upper half")
	h.alternate(game.player)
	await physics_frame
	_check(w.latch>0. and not game.has_sight(top,top+Vector3.FORWARD*2.),"real high shutter")
	h.advance(W.GRACE+.01)
	await physics_frame
	_check(w.latch==0. and game.has_sight(top,top+Vector3.FORWARD*2.),"timed latch releases")
	h.interact()
	h.advance(4.01)
	_check(r.errors==1 and r.stage==1,"standing too high")
	_place(at)
	h.alternate(game.player)
	h.interact()
	h.advance(4.01)
	_check(w.saved==2 and r.stage==2,"shutter locked on the return route")
	_place(W.station(2,w.home[2]))
	h.interact()
	h.advance(4.01)
	_place(Vector3(0,0,-13))
	h.interact()
	_check(w.off and r.completed and not works.fronts[0].visible and not works.fronts[1].visible,"shutdown suppresses both edges")
	game._return_to_menu()


func _eye() -> void:
	cases += 1
	for choice in ["fracture","west","east","reflect"]:
		await _live("glass","eye")
		var h = game.hall
		var r: Rules = h.rules
		var w := r.wave
		var p = game.powers
		var power := "witness" if choice=="reflect" else "blackout"
		var points: Array = []
		if choice=="reflect":
			for x in [-7,-3,3,7]:
				points.append(Vector3(x,0,4))
		elif choice=="fracture":
			points = [w.screen()+Vector3.BACK*.613,w.screen(),w.screen()+Vector3.LEFT*1.06]
		else:
			var horn := W.horn(1 if choice=="east" else -1)
			points = [horn+Vector3.BACK*1.2,horn+Vector3.BACK*2.]
		var at := _aim(power,choice,points)
		_check(at.is_finite(),"aim "+choice)
		if at.is_finite():
			_check(p.issue(power,at) and not p.issue(power,at),"paid intervention "+choice)
			var actor: EyesSurvivor = game.inspection.operator
			match choice:
				"fracture":
					actor.global_position = h.to_global(w.screen())
					actor.respawn_shield = .0
					actor.invulnerability = .0
					var hp := actor.health
					h.advance(W.ALARM-.01,actor)
					_check(w.broken==0 and actor.health==hp and h.works.zones[0].visible,"visible grace")
					h.advance(.02,actor)
					_check(w.broken==1 and w.debris>0. and actor.health==hp-W.CHIP_HIT,"bounded bite")
					actor.invulnerability = 0.
					h.advance(.46,actor)
					h.advance(W.SPLINTERS,actor)
					_check(actor.health==hp-W.CHIP_HIT and not h.works.zones[0].visible and h.works.splinters[0].visible,"one bite and inert residue")
					_check(w.shelter(W.station(0,w.home[0]),false) and h.works.target(power,w.screen()).is_empty(),"no revoked safe spot, no repeated shatter")
				"reflect":
					r.interact(0)
					h.advance(2.1,actor)
					_check(w.echo and h.works.fronts[1].visible,"visible early return")
					h.advance(1.34,actor)
					_check(not h.works.fronts[1].visible and r.stage==0 and r.errors==0,"false edge harmless")
				_:
					_check(w.duration()==(3.4 if choice=="west" else 4.6),"horn selected")
		game._return_to_menu()


func _deflection() -> void:
	cases += 1
	await _live("glass","survivor")
	var h = game.hall
	var w: W = h.rules.wave
	var actor: EyesSurvivor = game.player
	actor.respawn_shield = .0
	actor.invulnerability = .0
	actor.motion_reduced = false
	var bad := (w.home[0]+2)%3
	_place(W.station(0,bad))
	var hp := actor.health
	var at := actor.global_position
	h.interact()
	h.advance(W.PERIOD+.01)
	var shift := at.distance_to(actor.global_position)
	_check(is_equal_approx(shift,.75) and actor.health==hp-W.PULSE_HIT,"bounded deflection to a pocket")
	actor.invulnerability = 0.
	actor.health = 4.
	_place(W.station(0,bad))
	var home: Vector3 = game.trap_points[0]
	game.trap_points = game.trap_points.duplicate()
	game.trap_points[0] = at+Vector3.RIGHT*.5
	game.traps[0].state = "warning"
	h.interact()
	h.advance(W.PERIOD+.01)
	_check(actor.global_position==at and actor.health==1. and not actor.eliminated,"no forced entry into a hazard or lethal damage")
	game.trap_points[0] = home
	game.traps[0].state = "idle"
	game._return_to_menu()


func _partner() -> void:
	cases += 1
	await _live("glass","squad")
	var h = game.hall
	var w: W = h.rules.wave
	var works: Works = h.works
	_place(W.station(0,w.home[0]))
	h.interact()
	h.advance(4.01)
	_place(W.station(1,w.home[1])+Vector3.RIGHT*.48)
	h.alternate(game.player)
	var mate := works.assister
	_check(mate!=null and w.latch<=0.,"partner has to reach the latch")
	if mate!=null:
		var start := mate.global_position
		await _drive(mate,11.,func(): return works.assister==null)
		_check(mate.global_position.distance_to(start)>5. and w.latch>0. and h._nearest(mate)==w.home[1],"physical shutter operator")
	game._return_to_menu()


func _run() -> void:
	_shelter()
	await _setup()
	await _service()
	await _eye()
	await _partner()
	await _deflection()
	await _finish("Glass Symphony")
