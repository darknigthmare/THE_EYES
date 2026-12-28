extends Control
## Analogue and text readouts share the occupied objective panel. A trip
## must be legible without colour, sound, vibration or a moving needle.
const Clock = preload("res://scripts/whisper_clock.gd")
const CENTRE := Vector2(68,64)
const START := PI*1.04
const SWEEP := PI*0.92
const FACE := Color("1f3231")
const ETCH := Color("a8b7ae")
var heading: Label
var condition: Label
var instruction: Label
var reading: Label
var graduation := -1
var high := false
var static_needle := false


func build(ui) -> void:
	name = "WhisperMeter"
	size = ui.objective_detail_panel.size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.objective_detail_panel.add_child(self)
	heading = ui.label(self,"",Vector2(145,8),Vector2(332,22),15,ui.PAPER,ui.mono_font)
	condition = ui.label(self,"",Vector2(145,35),Vector2(332,26),17,ui.MINT,ui.mono_font)
	instruction = ui.label(self,"",Vector2(145,62),Vector2(332,25),16,ui.PAPER)
	reading = ui.label(self,"",Vector2(0,66),Vector2(136,23),15,ui.PAPER,ui.mono_font)
	reading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hide()


func apply(ui, data: Array, held: int, banked: int) -> void:
	visible = not data.is_empty() and held>=0
	ui.objective_label.visible = not visible
	if not visible:
		return
	var noise: int = clampi(floori(data[1]*100.0),0,100)
	var alarm: bool = data[2]>0.0
	var ringing: bool = data[3]>0.0
	var red := alarm or ringing
	var reduce: bool = ui.settings.reduced_motion
	var interval := 10 if reduce else 1
	var tick := floori(float(noise)/interval)*interval
	if tick!=graduation or red!=high or reduce!=static_needle:
		graduation = tick
		high = red
		static_needle = reduce
		queue_redraw()
	var large: bool = ui.bindings.options.large_text
	if heading.get_theme_font_size("font_size")!=(17 if large else 15):
		heading.add_theme_font_size_override("font_size",17 if large else 15)
		reading.add_theme_font_size_override("font_size",17 if large else 15)
		instruction.add_theme_font_size_override("font_size",19 if large else 16)
		condition.add_theme_font_size_override("font_size",19 if large else 17)
	var left := ceili(data[0])
	heading.text = "WHISPER %02d   %d LEFT   %02d:%02d"%[held+1,3-banked,left/60,left%60]
	reading.text = "%02d / %d"%[noise,roundi(Clock.TRIP*100)]
	condition.text = "STRAIN RISING" if noise>=40 else "QUIET"
	instruction.text = "Deliver to the northwest basin."
	if ringing:
		condition.text = "THE BASIN RANG"
		instruction.text = "Move into cover."
	elif alarm:
		condition.text = "STOP   /   %.1f s"%(ceilf(data[2]*10.0)/10.0)
		instruction.text = "Crouch or stand still."
	elif left<=10:
		condition.text = "BELL IN %d s"%left
		instruction.text = "Keep hold of the glass."
	elif noise>=40:
		instruction.text = "Walk to relieve the strain."
	condition.add_theme_color_override("font_color",ui.ROSE if red else (ui.GOLD if noise>=40 or left<=10 else ui.MINT))


func _ray(amount: float) -> Vector2:
	return Vector2.from_angle(START+amount*SWEEP)


func _draw() -> void:
	var ink := Color("ffaf90") if high else Color("f4e3bf")
	draw_arc(CENTRE,42,START,START+SWEEP,54,FACE,19.0,true)
	draw_arc(CENTRE,49,START+Clock.TRIP*SWEEP,START+SWEEP,24,Color("c48460"),5.,true)
	for i in 21:
		var ray := _ray(i/20.)
		draw_line(CENTRE+ray*(34 if i%2==0 else 40),CENTRE+ray*48,ETCH,2.0 if i%2==0 else 1.0,true)
	var limit := _ray(Clock.TRIP)
	var edge := limit.orthogonal()
	draw_colored_polygon(PackedVector2Array([CENTRE+limit*29,CENTRE+limit*53+edge*4,CENTRE+limit*53-edge*4]),Color("ffb865"))
	var ray := _ray(graduation/100.)
	draw_line(CENTRE,CENTRE+ray*47,ink,3.0,true)
	draw_circle(CENTRE,4.0,ink,true,-1,true)
	draw_line(Vector2(133,15),Vector2(133,81),Color("435854"),1.)
