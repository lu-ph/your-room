extends Node3D
## 程序化都市楼群：40~60 栋方盒写字楼，用单个 MultiMesh 一次绘制（核显/办公本友好）
## 扇形分布在落地窗外 35m~300m，楼底位于 Y=-60m 的街道，楼顶 -20m~+35m。

@export var building_count: int = 50
@export var min_radius: float = 35.0
@export var max_radius: float = 300.0
@export var base_y: float = -60.0
@export var top_min: float = -20.0
@export var top_max: float = 35.0
@export var seed_value: int = 20261215
@export var reference_point: Vector3 = Vector3(-2.0, 0.0, -3.0)
@export var exclusion_center: Vector3 = Vector3(-58.0, 0.0, 4.0)
@export var exclusion_radius: float = 78.0
@export var shader_path: String = "res://assets/shaders/city_windows.gdshader"


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.instance_count = building_count

	var box := BoxMesh.new()
	box.size = Vector3(1.0, 1.0, 1.0)
	var mat := ShaderMaterial.new()
	mat.shader = load(shader_path)
	box.material = mat
	mm.mesh = box

	var placed: Array[Vector3] = []
	var footprints: Array[float] = []

	for i in building_count:
		var pos := Vector3.ZERO
		var w := 0.0
		var d := 0.0
		var tries := 0
		while true:
			# 角度 0° = 正左(-X)，90° = 正后(-Z)；覆盖 L 型窗的扇形视野
			var ang := deg_to_rad(rng.randf_range(-55.0, 135.0))
			var r := min_radius + (max_radius - min_radius) * pow(rng.randf(), 1.35)
			var dir := Vector3(-cos(ang), 0.0, -sin(ang))
			pos = reference_point + dir * r
			pos.y = 0.0
			w = rng.randf_range(14.0, 34.0)
			d = rng.randf_range(14.0, 34.0)
			tries += 1
			var ok := true
			if Vector2(pos.x - exclusion_center.x, pos.z - exclusion_center.z).length() < exclusion_radius:
				ok = false
			for j in placed.size():
				var dist := Vector2(pos.x - placed[j].x, pos.z - placed[j].z).length()
				if dist < (w + footprints[j]) * 0.72:
					ok = false
					break
			if ok or tries > 80:
				break

		placed.append(pos)
		footprints.append(maxf(w, d))

		var top := rng.randf_range(top_min, top_max)
		var h := top - base_y
		var basis := Basis.IDENTITY.scaled(Vector3(w, h, d))
		var origin := Vector3(pos.x, base_y + h * 0.5, pos.z)
		mm.set_instance_transform(i, Transform3D(basis, origin))

	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Buildings"
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
