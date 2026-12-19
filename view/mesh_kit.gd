class_name MeshKit
extends RefCounted
## Meshes built in code and shared: bevelled boxes, chamfered cylinders, rings, flat symbols.
## Vertex colour carries a painted occlusion (darker low down), so one material serves many colours.

## Triangle orders for a quad: Godot treats clockwise as the front face.
const FLIP: PackedInt32Array = [0, 2, 1, 0, 3, 2]
const KEEP: PackedInt32Array = [0, 1, 2, 0, 2, 3]

static var _cache: Dictionary = {}


## Box centred on the origin with rounded edges. Bottom face left out when open_bottom.
static func rounded_box(size: Vector3, bevel: float, segments: int = 2, open_bottom: bool = false) -> ArrayMesh:
	var key: String = "box%s|%.3f|%d|%s" % [size, bevel, segments, open_bottom]
	if _cache.has(key):
		return _cache[key]
	var half: Vector3 = size * 0.5
	var b: float = minf(bevel, minf(half.x, minf(half.y, half.z)) * 0.95)
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Each face: axis index, sign. Grid runs over the other two axes.
	var faces: Array[Vector2i] = [Vector2i(1, 1), Vector2i(1, -1), Vector2i(0, 1), Vector2i(0, -1), Vector2i(2, 1), Vector2i(2, -1)]
	for f: Vector2i in faces:
		if open_bottom and f == Vector2i(1, -1):
			continue
		var ax: int = f.x
		var u_ax: int = (ax + 1) % 3
		var v_ax: int = (ax + 2) % 3
		var us: PackedFloat32Array = _edge_coords(half[u_ax], b, segments)
		var vs: PackedFloat32Array = _edge_coords(half[v_ax], b, segments)
		var n: int = us.size()
		var m: int = vs.size()
		var base: int = 0
		var verts: PackedVector3Array = PackedVector3Array()
		var norms: PackedVector3Array = PackedVector3Array()
		for j: int in m:
			for i: int in n:
				var p: Vector3 = Vector3.ZERO
				p[ax] = half[ax] * f.y
				p[u_ax] = us[i]
				p[v_ax] = vs[j]
				var inner: Vector3 = p.clamp(-half + Vector3.ONE * b, half - Vector3.ONE * b)
				var d: Vector3 = p - inner
				var nrm: Vector3 = d.normalized() if d.length() > 0.00001 else Vector3.ZERO
				if nrm == Vector3.ZERO:
					nrm[ax] = float(f.y)
				verts.append(inner + nrm * b)
				norms.append(nrm)
		for j: int in m - 1:
			for i: int in n - 1:
				var a: int = base + j * n + i
				var quad: Array[int] = [a, a + 1, a + n + 1, a + n]
				# Keep triangles facing out whichever way the grid runs.
				var e1: Vector3 = verts[quad[1]] - verts[quad[0]]
				var e2: Vector3 = verts[quad[2]] - verts[quad[0]]
				var outward: bool = e1.cross(e2).dot(norms[quad[0]] + norms[quad[2]]) >= 0.0
				for k: int in (FLIP if outward else KEEP):
					var idx: int = quad[k]
					st.set_normal(norms[idx])
					st.set_color(_ao(verts[idx], norms[idx], half.y))
					st.add_vertex(verts[idx])
	var mesh: ArrayMesh = st.commit()
	_cache[key] = mesh
	return mesh


static func _edge_coords(h: float, b: float, segments: int) -> PackedFloat32Array:
	var out: PackedFloat32Array = PackedFloat32Array()
	for i: int in segments + 1:
		out.append(-h + b * (1.0 - cos(PI * 0.5 * float(i) / segments)))
	for i: int in segments + 1:
		out.append(h - b + b * sin(PI * 0.5 * float(i) / segments))
	return out


static func _ao(p: Vector3, n: Vector3, half_h: float) -> Color:
	var hf: float = clampf((p.y + half_h) / maxf(half_h * 2.0, 0.0001), 0.0, 1.0)
	var k: float = 0.7 + 0.18 * hf + 0.12 * (n.y * 0.5 + 0.5)
	return Color(k, k, k)


## Cylinder along Y with chamfered rims.
static func chamfer_cylinder(radius: float, height: float, chamfer: float, sides: int = 16) -> ArrayMesh:
	var key: String = "cyl%.3f|%.3f|%.3f|%d" % [radius, height, chamfer, sides]
	if _cache.has(key):
		return _cache[key]
	var h: float = height * 0.5
	var c: float = minf(chamfer, minf(radius, h) * 0.9)
	var d: float = 0.7071
	# Profile points: radius, y, normal (radial, y).
	var prof: Array[Vector4] = [
		Vector4(0.0, -h, 0.0, -1.0), Vector4(radius - c, -h, 0.0, -1.0),
		Vector4(radius - c, -h, d, -d), Vector4(radius, -h + c, d, -d),
		Vector4(radius, -h + c, 1.0, 0.0), Vector4(radius, h - c, 1.0, 0.0),
		Vector4(radius, h - c, d, d), Vector4(radius - c, h, d, d),
		Vector4(radius - c, h, 0.0, 1.0), Vector4(0.0, h, 0.0, 1.0),
	]
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k: int in prof.size() - 1:
		var p0: Vector4 = prof[k]
		var p1: Vector4 = prof[k + 1]
		if is_equal_approx(p0.x, p1.x) and is_equal_approx(p0.y, p1.y):
			continue
		for s: int in sides:
			var a0: float = TAU * s / sides
			var a1: float = TAU * (s + 1) / sides
			var pts: Array[Vector3] = [_ring_pt(p0, a0), _ring_pt(p1, a0), _ring_pt(p1, a1), _ring_pt(p0, a1)]
			var nrs: Array[Vector3] = [_ring_n(p0, a0), _ring_n(p1, a0), _ring_n(p1, a1), _ring_n(p0, a1)]
			var cols: Array[Color] = [_ao(pts[0], nrs[0], h), _ao(pts[1], nrs[1], h), _ao(pts[2], nrs[2], h), _ao(pts[3], nrs[3], h)]
			add_tri(st, pts, nrs, cols, 0, 1, 2)
			add_tri(st, pts, nrs, cols, 0, 2, 3)
	var mesh: ArrayMesh = st.commit()
	_cache[key] = mesh
	return mesh


static func _ring_pt(p: Vector4, a: float) -> Vector3:
	return Vector3(cos(a) * p.x, p.y, sin(a) * p.x)


static func _ring_n(p: Vector4, a: float) -> Vector3:
	return Vector3(cos(a) * p.z, p.w, sin(a) * p.z).normalized()


## Flat ring lying in the XZ plane, facing up.
static func ring(inner: float, outer: float, sides: int = 24) -> ArrayMesh:
	var key: String = "ring%.3f|%.3f|%d" % [inner, outer, sides]
	if _cache.has(key):
		return _cache[key]
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s: int in sides:
		var a0: float = TAU * s / sides
		var a1: float = TAU * (s + 1) / sides
		var pts: Array[Vector3] = [
			Vector3(cos(a0) * inner, 0, sin(a0) * inner), Vector3(cos(a0) * outer, 0, sin(a0) * outer),
			Vector3(cos(a1) * outer, 0, sin(a1) * outer), Vector3(cos(a1) * inner, 0, sin(a1) * inner),
		]
		var nrs: Array[Vector3] = [Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP]
		var cols: Array[Color] = [Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE]
		add_tri(st, pts, nrs, cols, 0, 1, 2)
		add_tri(st, pts, nrs, cols, 0, 2, 3)
	var mesh: ArrayMesh = st.commit()
	_cache[key] = mesh
	return mesh


## A 2D outline (x right, y down) raised into a thin slab lying on XZ, top at y = height.
static func extruded(key: String, outline: PackedVector2Array, height: float) -> ArrayMesh:
	var ck: String = "ext%s|%.3f" % [key, height]
	if _cache.has(ck):
		return _cache[ck]
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tris: PackedInt32Array = Geometry2D.triangulate_polygon(outline)
	var up: Array[Vector3] = [Vector3.UP, Vector3.UP, Vector3.UP]
	var white: Array[Color] = [Color.WHITE, Color.WHITE, Color.WHITE]
	for i: int in range(0, tris.size(), 3):
		var tri: Array[Vector3] = []
		for k: int in 3:
			var p: Vector2 = outline[tris[i + k]]
			tri.append(Vector3(p.x, height, p.y))
		add_tri(st, tri, up, white, 0, 1, 2)
	var n: int = outline.size()
	var centre: Vector2 = Vector2.ZERO
	for p: Vector2 in outline:
		centre += p / n
	var grey: Array[Color] = [Color(0.8, 0.8, 0.8), Color(0.8, 0.8, 0.8), Color(0.8, 0.8, 0.8), Color(0.8, 0.8, 0.8)]
	for i: int in n:
		var a: Vector2 = outline[i]
		var b: Vector2 = outline[(i + 1) % n]
		var e: Vector2 = (b - a).normalized()
		var side: Vector2 = Vector2(e.y, -e.x)
		if side.dot((a + b) * 0.5 - centre) < 0.0:
			side = -side
		var nrm: Vector3 = Vector3(side.x, 0, side.y)
		var quad: Array[Vector3] = [Vector3(a.x, 0, a.y), Vector3(b.x, 0, b.y), Vector3(b.x, height, b.y), Vector3(a.x, height, a.y)]
		var nq: Array[Vector3] = [nrm, nrm, nrm, nrm]
		add_tri(st, quad, nq, grey, 0, 1, 2)
		add_tri(st, quad, nq, grey, 0, 2, 3)
	var mesh: ArrayMesh = st.commit()
	_cache[ck] = mesh
	return mesh


## Raised colour-blind mark for HueArt.SYMBOLS, about one unit across.
static func symbol(name: String, height: float = 0.06) -> ArrayMesh:
	if name == "ring":
		return _ring_slab(0.28, 0.46, height)
	return extruded(name, symbol_outline(name), height)


static func symbol_outline(name: String) -> PackedVector2Array:
	var r: float = 0.5
	match name:
		"circle":
			return _circle(r * 0.8, 20)
		"triangle":
			return PackedVector2Array([Vector2(0, -r), Vector2(r * 0.9, r * 0.7), Vector2(-r * 0.9, r * 0.7)])
		"star":
			return StarRow.star_points(Vector2.ZERO, r * 1.05)
		"diamond":
			return PackedVector2Array([Vector2(0, -r), Vector2(r * 0.8, 0), Vector2(0, r), Vector2(-r * 0.8, 0)])
		"square":
			return PackedVector2Array([Vector2(-0.36, -0.36), Vector2(0.36, -0.36), Vector2(0.36, 0.36), Vector2(-0.36, 0.36)])
		"cross":
			var a: float = 0.45
			var t: float = 0.15
			return PackedVector2Array([Vector2(-t, -a), Vector2(t, -a), Vector2(t, -t), Vector2(a, -t), Vector2(a, t), Vector2(t, t), Vector2(t, a), Vector2(-t, a), Vector2(-t, t), Vector2(-a, t), Vector2(-a, -t), Vector2(-t, -t)])
		"bar":
			return PackedVector2Array([Vector2(-0.48, -0.16), Vector2(0.48, -0.16), Vector2(0.48, 0.16), Vector2(-0.48, 0.16)])
	return _circle(r * 0.5, 12)


static func _circle(r: float, n: int) -> PackedVector2Array:
	var out: PackedVector2Array = PackedVector2Array()
	for i: int in n:
		var a: float = TAU * i / n
		out.append(Vector2(cos(a), sin(a)) * r)
	return out


static func _ring_slab(inner: float, outer: float, height: float) -> ArrayMesh:
	var key: String = "ringslab%.3f|%.3f|%.3f" % [inner, outer, height]
	if _cache.has(key):
		return _cache[key]
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides: int = 20
	for s: int in sides:
		var a0: float = TAU * s / sides
		var a1: float = TAU * (s + 1) / sides
		var c0: Vector3 = Vector3(cos(a0), 0, sin(a0))
		var c1: Vector3 = Vector3(cos(a1), 0, sin(a1))
		var top: Array[Vector3] = [c0 * inner + Vector3.UP * height, c0 * outer + Vector3.UP * height, c1 * outer + Vector3.UP * height, c1 * inner + Vector3.UP * height]
		var up: Array[Vector3] = [Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP]
		var white: Array[Color] = [Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE]
		add_tri(st, top, up, white, 0, 1, 2)
		add_tri(st, top, up, white, 0, 2, 3)
		var outer_q: Array[Vector3] = [c0 * outer, c1 * outer, c1 * outer + Vector3.UP * height, c0 * outer + Vector3.UP * height]
		var on: Vector3 = ((c0 + c1) * 0.5).normalized()
		var grey: Array[Color] = [Color(0.8, 0.8, 0.8), Color(0.8, 0.8, 0.8), Color(0.8, 0.8, 0.8), Color(0.8, 0.8, 0.8)]
		add_tri(st, outer_q, [on, on, on, on], grey, 0, 1, 2)
		add_tri(st, outer_q, [on, on, on, on], grey, 0, 2, 3)
	var mesh: ArrayMesh = st.commit()
	_cache[key] = mesh
	return mesh


## Paint roller handle: a steel rod out from the sleeve and a wooden grip, pointing along +Z.
static func roller_handle() -> ArrayMesh:
	if _cache.has("handle"):
		return _cache["handle"]
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rod: ArrayMesh = chamfer_cylinder(0.035, 0.34, 0.01, 8)
	var grip: ArrayMesh = chamfer_cylinder(0.085, 0.3, 0.04, 12)
	var lay: Basis = Basis(Vector3.RIGHT, PI * 0.5)
	st.append_from(rod, 0, Transform3D(lay, Vector3(0, 0, 0.3)))
	st.append_from(grip, 0, Transform3D(lay, Vector3(0, 0, 0.6)))
	var mesh: ArrayMesh = st.commit()
	# Recolour: steel rod grey, grip wood.
	var arrays: Array = mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var cols: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	for i: int in verts.size():
		var base: Color = Color("#b9bec9") if verts[i].z < 0.46 else Color("#c08a55")
		cols[i] = base * cols[i].r
		cols[i].a = 1.0
	arrays[Mesh.ARRAY_COLOR] = cols
	var out: ArrayMesh = ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_cache["handle"] = out
	return out


static func triangle_count(mesh: Mesh) -> int:
	var n: int = 0
	for s: int in mesh.get_surface_count():
		var arrays: Array = mesh.surface_get_arrays(s)
		var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		if idx.size() > 0:
			n += idx.size() / 3
		else:
			n += (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
	return n


## Adds a quad to a triangle SurfaceTool, wound to face along n.
static func add_quad(st: SurfaceTool, p: Array[Vector3], uv: Array[Vector2], n: Vector3, col: Color) -> void:
	var outward: bool = (p[1] - p[0]).cross(p[2] - p[0]).dot(n) >= 0.0
	for k: int in (FLIP if outward else KEEP):
		st.set_normal(n)
		st.set_color(col)
		st.set_uv(uv[k])
		st.add_vertex(p[k])


## Adds one triangle of pts, wound so its front faces along its normals. Degenerate ones are skipped.
static func add_tri(st: SurfaceTool, pts: Array[Vector3], nrs: Array[Vector3], cols: Array[Color], i0: int, i1: int, i2: int) -> void:
	var face: Vector3 = (pts[i1] - pts[i0]).cross(pts[i2] - pts[i0])
	if face.length_squared() < 1e-12:
		return
	var order: PackedInt32Array = [i0, i2, i1] if face.dot(nrs[i0] + nrs[i1] + nrs[i2]) >= 0.0 else [i0, i1, i2]
	for k: int in order:
		st.set_normal(nrs[k])
		st.set_color(cols[k])
		st.add_vertex(pts[k])
