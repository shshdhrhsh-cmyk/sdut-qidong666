extends SceneTree

# Supply the absolute path of the old greenbelt.gd after --.
# Synthetic, reproducible R8 workload. Includes row staging and mip generation.
func _initialize():
	var args := OS.get_cmdline_user_args()
	if args.size() != 1 or not args[0].is_absolute_path():
		printerr("Expected an absolute path to the baseline greenbelt.gd after --")
		quit(1)
		return
	var scripts := [load(args[0]), load("res://greenbelt.gd")]
	var rng := RandomNumberGenerator.new()
	rng.seed = 441
	var points := PackedVector2Array()
	var heights := PackedFloat32Array()
	for i in 12574:
		points.append(Vector2(rng.randf_range(-750,1298), rng.randf_range(-1140,396)))
		heights.append(rng.randf_range(5,16))
	var expected := PackedByteArray()
	var timings := []
	for pair in 9:
		var row := [0,0]
		for pass_id in 2:
			var index := (pair + pass_id) % 2
			var belt = scripts[index].new()
			var start := Time.get_ticks_usec()
			belt.coverage.resize(1024*768)
			if index == 1:
				belt.initial_pixels.resize(1024*768)
			for i in points.size():
				belt.shadow(points[i], heights[i])
			if index == 1:
				belt.shade.set_data(1024,768,false,Image.FORMAT_R8,belt.initial_pixels)
				belt.initial_pixels.clear()
			belt.shade.generate_mipmaps()
			row[index] = Time.get_ticks_usec() - start
			if expected.is_empty():
				expected = belt.shade.get_data()
			elif expected != belt.shade.get_data():
				printerr("Shadow bytes changed")
				quit(1)
				return
		if pair > 0:
			timings.append(row)
	print("SHADE ", JSON.stringify({"columns_us": ["baseline","updated"], "pairs": timings,
			"image_bytes": expected.size()}))
	quit()
