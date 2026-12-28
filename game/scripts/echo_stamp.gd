extends Control
## Enamel silhouettes are independent of text, colour and sound. A false
## impression has a broken rim and a strike across its face.

var sign_id := 0
var lit := false
var crossed := false


func display(illuminated: bool, scratched: bool) -> void:
	lit = illuminated
	crossed = scratched and lit
	queue_redraw()


func _draw() -> void:
	var c := size*.5
	var ink := Color("201b17") if lit else Color("cac5b4")
	var ring := ink if lit else Color("806e50")
	draw_circle(c,34.,Color("d4b989") if lit else Color("171b19"),true,-1.,true)
	if crossed:
		for i in 12:
			draw_arc(c,30.,i*PI/6.,i*PI/6.+.32,12,ring,2.,true)
	else:
		draw_arc(c,30.,0.,TAU,60,ring,1.6,true)
		draw_arc(c,34.,0.,TAU,60,ring,1.,true)
	match sign_id:
		0: # eyelet
			draw_arc(c,15.,0.,TAU,48,ink,3.,true)
			draw_circle(c,5.,ink,true,-1.,true)
		1: # tuning fork
			draw_polyline(PackedVector2Array([c+Vector2(-12,-16),c+Vector2(-12,0),
					c+Vector2(0,7),c+Vector2(12,0),c+Vector2(12,-16)]),ink,3.,true)
			draw_line(c+Vector2(0,6),c+Vector2(0,19),ink,3.,true)
		2: # plumb
			draw_polyline(PackedVector2Array([c+Vector2(0,-19),c+Vector2(16,12),
					c+Vector2(-16,12),c+Vector2(0,-19)]),ink,3.,true)
			draw_line(c+Vector2(0,12),c+Vector2(0,19),ink,3.,true)
		3: # window
			draw_rect(Rect2(c-Vector2(14,14),Vector2(28,28)),ink,false,3.,true)
			draw_line(c+Vector2(-14,0),c+Vector2(14,0),ink,3.,true)
			draw_line(c+Vector2(0,14),c+Vector2(0,-14),ink,3.,true)
	if crossed:
		var cut := Vector2(32,-30)
		draw_line(c-cut,c+cut,Color("f7eadd"),9.,true)
		draw_line(c-cut,c+cut,Color("621e16"),5.,true)
