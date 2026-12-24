# AIMERGENT M1 — Tests de données (unité)

extends Node

class_name TestSubstances

func _ready():
    var registry = SubstanceRegistry.new()

    # --- Création d'une substance ---
    var glucose = Substance.new()
    glucose.id = 1
    glucose.name = "glucose"
    glucose.formula = "C6H12O6"
    glucose.unit = "UQS"

    assert(glucose.id == 1, "id doit être 1")
    assert(glucose.name == "glucose", "nom")
    assert(glucose.formula == "C6H12O6", "formule")
    assert(glucose.unit == "UQS", "unité")

    # --- Unicité des identifiants ---
    var other = Substance.new()
    other.id = 2
    other.name = "oxygen"
    assert(other.id != 1, "ID unique")

    # --- Référence valide ---
    assert(registry.get_substance(1) is not null, "substance 1 trouvée")
    assert(registry.get_substance(999) is null, "substance inexistante retournée null")

    # --- Validation de référence ---
    assert(registry.validate_reference(0, 101, 1), "reference valide acceptée")
    assert(not registry.validate_reference(0, 101, 999), "référence inconnue rejetée")

    print("TestSubstances OK")
