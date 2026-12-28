# AIMERGENT M1 — Tests de validation des réactions (unité)
# Convention : expose `run_test(t: TestHarness)` utilisée par les runners.
# assert() GDScript n'est pas utilisé : il est évalué seulement en mode debug
# et ne lève pas d'exception ; le TestHarness garantit le comptage pass/fail.

class_name TestReactionValidator
extends RefCounted

func run_test(t: TestHarness) -> void:
	var validator = ReactionValidator.new()

	# --- Règle implémentée : au moins un réactif ---
	var no_reactants = MetabolicReaction.new()
	no_reactants.products.append([2, 1.0])
	t.ok(not validator.validate(no_reactants), "réaction sans réactif invalide")

	# --- Règle implémentée : au moins un produit (spécification M1) ---
	var no_products = MetabolicReaction.new()
	no_products.reactants.append([1, 1.0])
	t.ok(not validator.validate(no_products), "réaction sans produit invalide")

	# --- Règle implémentée : coefficient strictement positif (> 0) ---
	var bad_coeff = MetabolicReaction.new()
	bad_coeff.reactants.append([1, 0.0])
	bad_coeff.products.append([2, 1.0])
	t.ok(not validator.validate(bad_coeff), "coefficient <= 0 invalide")

	# --- Test coefficient NaN ---
	var nan_coeff = MetabolicReaction.new()
	nan_coeff.reactants.append([1, float("nan")])
	nan_coeff.products.append([2, 1.0])
	t.ok(not validator.validate(nan_coeff), "coefficient NaN invalide")

	# --- Test coefficient INF ---
	var inf_coeff = MetabolicReaction.new()
	inf_coeff.reactants.append([1, float("inf")])
	inf_coeff.products.append([2, 1.0])
	t.ok(not validator.validate(inf_coeff), "coefficient INF invalide")

	# --- Règle implémentée : aucun doublon intra-réactifs ---
	var dup_reactants = MetabolicReaction.new()
	dup_reactants.reactants.append([1, 1.0])
	dup_reactants.reactants.append([1, 2.0])
	dup_reactants.products.append([2, 1.0])
	t.ok(not validator.validate(dup_reactants), "doublon intra-réactifs invalide")

	# --- Règle implémentée : aucun doublon intra-produits ---
	var dup_products = MetabolicReaction.new()
	dup_products.reactants.append([1, 1.0])
	dup_products.products.append([2, 1.0])
	dup_products.products.append([2, 2.0])
	t.ok(not validator.validate(dup_products), "doublon intra-produits invalide")

	# --- Réaction structurellement valide (implémentée) ---
	var valid = MetabolicReaction.new()
	valid.reactants.append([1, 1.0])
	valid.products.append([2, 2.0])
	t.ok(validator.validate(valid), "réaction avec réactifs et produits valide")

	# NOTE : règles NON couvertes par ce stub (attendues du moteur réel) :
	#   - existence des substance_id dans le registre global ;
	#   - unicité du reaction_id dans la configuration ;
	#   - cohérence des champs ΔG (présence/type/conditions) ;
	#   - `fraction_recuperee` ∈ [0, 1] ;
	#   - `limite_debit` ≥ 0 ;
	#   - `conditions` vide en M1 ;
	#   - solde net tous nuls avec `energie_attribuee_par_UR > 0`.

func expected_assertions() -> int:
	return 8