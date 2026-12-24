extends Node

extends Node

func _ready():
    var result = ProjectSettings.get_setting("run_tests")
    if result:
        print("Running tests...")
        # This is a placeholder; actual test execution will be handled by a script.
    else:
        print("No tests configured.")