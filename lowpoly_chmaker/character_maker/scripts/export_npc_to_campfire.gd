extends SceneTree
## CLI wrapper to export one or multiple .npc presets into Campfire-ready GLB + import/scene bundles.


func _initialize():
	call_deferred("_run")


func _run():
	var args := OS.get_cmdline_user_args()
	var npc_names: PackedStringArray = []
	var out_glb := ""
	var campfire_root := ""
	var export_all := false
	var keep_inner := false
	var write_scene := true
	var force_scene := false
	var run_reimport := false

	var i := 0
	while i < args.size():
		match args[i]:
			"--npc":
				i += 1
				if i < args.size():
					npc_names.append(args[i])
			"--npcs":
				i += 1
				if i < args.size():
					for part in args[i].split(",", false):
						npc_names.append(part.strip_edges())
			"--all":
				export_all = true
			"--out":
				i += 1
				if i < args.size():
					out_glb = args[i]
			"--campfire-root":
				i += 1
				if i < args.size():
					campfire_root = args[i]
			"--keep-inner-body":
				keep_inner = true
			"--no-scene":
				write_scene = false
			"--force-scene":
				force_scene = true
			"--reimport":
				run_reimport = true
		i += 1

	if export_all:
		npc_names = CampfireExporter.list_preset_names()

	if npc_names.is_empty():
		printerr("Usage: -- (--npc <name> | --npcs a,b | --all) [--out <file.glb>] [--campfire-root <dir>] [--reimport] [--no-scene] [--force-scene] [--keep-inner-body]")
		quit(2)
		return

	if out_glb != "" and npc_names.size() > 1:
		printerr("--out can only be combined with a single --npc.")
		quit(2)
		return

	var items := []
	for n in npc_names:
		var stem := n.get_file().trim_suffix(".npc")
		items.append({
			"name": stem,
			"npc": n,
			"out": out_glb,
			"keep_inner_body": keep_inner,
		})

	var res := CampfireExporter.export_batch(
		items,
		campfire_root,
		keep_inner,
		true,
		write_scene,
		force_scene,
		run_reimport
	)
	for line in res["output"]:
		print(line)
	if not res["ok"]:
		printerr("Export failed: ", res["error"])
		quit(1)
		return
	for entry in res["exported"]:
		print("CAMPFIRE_EXPORTED=", JSON.stringify(entry))
	quit(0)
