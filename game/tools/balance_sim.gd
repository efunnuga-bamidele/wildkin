## Prints the opening-chapter balance report (see opening_sim.gd).
##
##   godot --headless --path game -s tools/balance_sim.gd -- [seeds=30] [wild_per_route=4] [smart]
extends SceneTree


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var seeds := int(args[0]) if args.size() > 0 else 30
	var sim := OpeningSim.new()
	if args.size() > 1:
		sim.wild_per_route = int(args[1])
	sim.smart_lead = args.size() > 2 and args[2] == "smart"
	sim.run(seeds)
	sim.report(seeds)
	quit(0)
