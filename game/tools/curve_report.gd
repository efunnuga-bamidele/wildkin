## Prints the required-battle difficulty curve (tools/curve_sim.gd).
extends SceneTree


func _initialize() -> void:
	print("  #  top   avg  cap  keeper")
	for r in CurveSim.curve():
		print("%3d  %3d  %4.1f  %3d  %s%s" % [r["n"], r["top"], r["avg"], r["cap"], r["who"], "  <-- over cap" if r["top"] > r["cap"] else ""])
	quit()
