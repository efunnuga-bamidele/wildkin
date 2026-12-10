## Prints the whole-campaign balance report (tools/campaign_sim.gd).
##   godot --headless --path game -s tools/campaign_report.gd -- [seeds=10] [wild_per_route=2]
extends SceneTree


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var seeds := int(args[0]) if args.size() > 0 else 10
	var sim := CampaignSim.new()
	sim.wild_per_route = int(args[1]) if args.size() > 1 else 2
	sim.smart_lead = true
	sim.run(seeds)
	sim.report(seeds)
	quit(0)
