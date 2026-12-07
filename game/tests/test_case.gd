## Base class for tests: assertion helpers that record failures.
extends RefCounted

var failures: Array[String] = []


func check(cond: bool, msg: String = "") -> void:
	if not cond:
		failures.append("expected true: " + msg)


func eq(actual: Variant, expected: Variant, msg: String = "") -> void:
	if typeof(actual) != typeof(expected) or actual != expected:
		failures.append("%s: expected %s, got %s" % [msg, var_to_str(expected), var_to_str(actual)])


func near(actual: float, expected: float, tol: float = 0.0001, msg: String = "") -> void:
	if absf(actual - expected) > tol:
		failures.append("%s: expected %f (+/-%f), got %f" % [msg, expected, tol, actual])
