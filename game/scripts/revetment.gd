extends RefCounted
## Mineral substrate, old paint, lining and trim. The layout index also
## selects the finish on the matching deck. Maps stay shared between floors.
const SKIN := preload("res://assets/materials/revetment.gdshader")
const PALETTE := {
	"carnival":["705644","442427","aa8a61"],
	"archive":["717363","38514f","a49a7e"],
	"dollhouse":["806659","573736","ad936e"],
	"void":["485360","293945","9aa1a2"]
}


static func make(arena: EyesArena, id: String, deck := 0.0, edge := 0.0) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = SKIN
	var m := arena.mats
	mat.set_shader_parameter("pattern",PALETTE.keys().find(id))
	mat.set_shader_parameter("plaster",m.stone.albedo_texture)
	mat.set_shader_parameter("relief",m.stone.normal_texture)
	mat.set_shader_parameter("wear",m.stone.ao_texture)
	mat.set_shader_parameter("oxide",m.iron.albedo_texture)
	mat.set_shader_parameter("datum",deck)
	mat.set_shader_parameter("gallery_edge",edge)
	mat.set_shader_parameter("flake",Color(PALETTE[id][0]))
	mat.set_shader_parameter("sill",Color(PALETTE[id][1]))
	mat.set_shader_parameter("pinstripe",Color(PALETTE[id][2]))
	return mat
