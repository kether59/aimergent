extends Node

# Simple runner for tests that extend Node and define _ready().
# Pour une exécution headless via SceneTree, utilisez test_runner_main.gd.

class_name TestRunner

func _ready():
    var tests = []
    
    # Add all test classes to the test suite
    tests.append(TestSubstances.new())
    tests.append(TestReactionValidator.new())
    
    print("Running AIMERGENT M1 tests...")
    
    for test in tests:
        test._ready()
    
    print("Tests completed.")
    get_tree().quit(0)