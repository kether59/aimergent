# AIMERGENT M1 — ReactionValidator (design 03 §2.B et §6, 01 §5.1, T-17, T-19).
#
# Validation de CONFIGURATION des réactions, avant toute exécution.
# Ne calcule ni avancement, ni demande, ni énergie (03 §2.B). Sans état.
#
# Contrôles structurels uniquement. Le contrôle scientifique des conditions ΔG
# (01 §5.1.1, niveau 2) reste humain et n'est pas réalisé ici.
#
# Choix documentés (non tranchés par 01/02/03) :
#   - validate() et validate_all() reçoivent le registre en argument (décision 2,
#     aligné sur 03 §2.B et 03 §6).
#   - Soldes nets : comparaison exacte à 0.0. Les coefficients sont des valeurs de
#     configuration, et une substance n'apparaît qu'une fois par liste : le solde est
#     une différence unique, sans accumulation. Le seuil de tolérance du domaine UQS
#     n'est pas fixé (03 §10.1) ; à reprendre quand il le sera.
#   - validate_all([]) retourne OK_EMPTY : une configuration sans réaction est valide.
#   - Pas de règle de signe sur reaction_id : aucune règle documentaire.
#   - Le message d'erreur contient toujours l'identifiant de la réaction concernée.
#
# Catégories utilisées (existantes dans OpResult, aucune ajoutée) :
#   INVALID_VALUE   : valeur énergétique non finie ; registre ou réaction nulle ;
#   INVALID_TYPE    : entrée mal formée, identifiant non entier, coefficient non numérique ;
#   INVALID_CONFIG  : absence de réactif/produit, coefficient ≤ 0, doublon, soldes nets, ΔG incohérent,
#                     conditions non vides, reaction_id dupliqué ; paramètres énergétiques négatifs
#                     ou hors bornes (energie_attribuee_par_UR < 0, fraction_recuperee hors [0, 1],
#                     limite_debit < 0) : D7 ;
#   UNKNOWN_SUBSTANCE : substance_id non déclaré dans le registre.

class_name ReactionValidator
extends RefCounted


## Valide une réaction. Retourne OK_EMPTY si valide, sinon ERROR (catégorie et contexte renseignés).
func validate(reaction: MetabolicReaction, registry: SubstanceRegistry) -> OpResult:
	if reaction == null:
		return OpResult.error(OpResult.ErrorCategory.INVALID_VALUE, "réaction nulle")
	var rid: int = reaction.reaction_id
	if registry == null:
		return _fail(OpResult.ErrorCategory.INVALID_VALUE, rid, "registre de substances nul")

	if reaction.reactants.is_empty():
		return _fail(OpResult.ErrorCategory.INVALID_CONFIG, rid, "aucun réactif")
	if reaction.products.is_empty():
		return _fail(OpResult.ErrorCategory.INVALID_CONFIG, rid, "aucun produit")

	var check: OpResult = _check_entries(rid, reaction.reactants, "réactif", registry)
	if check.is_error():
		return check
	check = _check_entries(rid, reaction.products, "produit", registry)
	if check.is_error():
		return check

	check = _check_numeric(reaction)
	if check.is_error():
		return check

	check = _check_delta_g(reaction)
	if check.is_error():
		return check

	if reaction.conditions.size() > 0:
		return _fail(OpResult.ErrorCategory.INVALID_CONFIG, rid, "conditions de fonctionnement non vides (liste vide obligatoire en M1)")

	check = _check_net_balance(reaction)
	if check.is_error():
		return check

	return OpResult.ok_empty()


## Valide une configuration complète : chaque réaction, et unicité des reaction_id.
## Retourne la première erreur rencontrée, ou OK_EMPTY.
func validate_all(reactions: Array[MetabolicReaction], registry: SubstanceRegistry) -> OpResult:
	var seen_ids: Dictionary = {}
	for reaction in reactions:
		var check: OpResult = validate(reaction, registry)
		if check.is_error():
			return check
		if seen_ids.has(reaction.reaction_id):
			return _fail(OpResult.ErrorCategory.INVALID_CONFIG, reaction.reaction_id, "reaction_id dupliqué dans la configuration")
		seen_ids[reaction.reaction_id] = true
	return OpResult.ok_empty()


func _fail(category: OpResult.ErrorCategory, reaction_id: int, message: String) -> OpResult:
	return OpResult.error(category, "réaction %d : %s" % [reaction_id, message])


# Forme, type, finitude, positivité, doublons et références d'une liste d'entrées.
func _check_entries(reaction_id: int, entries: Array, role: String, registry: SubstanceRegistry) -> OpResult:
	var seen: Dictionary = {}
	for entry in entries:
		if not (entry is Array) or entry.size() != 2:
			return _fail(OpResult.ErrorCategory.INVALID_TYPE, reaction_id, "%s mal formé : [substance_id, coefficient] attendu" % role)
		var substance_id: Variant = entry[0]
		var coefficient: Variant = entry[1]
		if typeof(substance_id) != TYPE_INT:
			return _fail(OpResult.ErrorCategory.INVALID_TYPE, reaction_id, "%s : substance_id non entier" % role)
		if typeof(coefficient) != TYPE_FLOAT and typeof(coefficient) != TYPE_INT:
			return _fail(OpResult.ErrorCategory.INVALID_TYPE, reaction_id, "%s %d : coefficient non numérique" % [role, substance_id])
		var value: float = float(coefficient)
		if not is_finite(value):
			return _fail(OpResult.ErrorCategory.INVALID_VALUE, reaction_id, "%s %d : coefficient NaN ou infini" % [role, substance_id])
		if value <= 0.0:
			return _fail(OpResult.ErrorCategory.INVALID_CONFIG, reaction_id, "%s %d : coefficient non strictement positif" % [role, substance_id])
		if seen.has(substance_id):
			return _fail(OpResult.ErrorCategory.INVALID_CONFIG, reaction_id, "substance %d en double dans les %ss" % [substance_id, role])
		seen[substance_id] = true
		if not registry.is_declared(substance_id):
			return _fail(OpResult.ErrorCategory.UNKNOWN_SUBSTANCE, reaction_id, "substance %d non déclarée dans le registre" % substance_id)
	return OpResult.ok_empty()


# Valeurs énergétiques et paramètres : finitude et bornes.
func _check_numeric(reaction: MetabolicReaction) -> OpResult:
	var rid: int = reaction.reaction_id
	var energy: float = reaction.energie_attribuee_par_UR
	if not is_finite(energy):
		return _fail(OpResult.ErrorCategory.INVALID_VALUE, rid, "énergie attribuée non renseignée ou non finie")
	if energy < 0.0:
		return _fail(OpResult.ErrorCategory.INVALID_CONFIG, rid, "énergie attribuée négative (D7)")
	var fraction: float = reaction.fraction_recuperee
	if not is_finite(fraction):
		return _fail(OpResult.ErrorCategory.INVALID_VALUE, rid, "fraction récupérée non renseignée ou non finie")
	if fraction < 0.0 or fraction > 1.0:
		return _fail(OpResult.ErrorCategory.INVALID_CONFIG, rid, "fraction récupérée hors de [0, 1] (D7)")
	var limit: float = reaction.limite_debit
	if not is_finite(limit):
		return _fail(OpResult.ErrorCategory.INVALID_VALUE, rid, "limite de débit non renseignée ou non finie")
	if limit < 0.0:
		return _fail(OpResult.ErrorCategory.INVALID_CONFIG, rid, "limite de débit négative (D7)")
	return OpResult.ok_empty()


# Matrice de validation ΔG (01 §13.1.1, T-17 ; 02 §6.1).
func _check_delta_g(reaction: MetabolicReaction) -> OpResult:
	var rid: int = reaction.reaction_id
	var has_conditions: bool = reaction.delta_g_conditions.strip_edges() != ""
	if reaction.has_delta_g_reaction:
		if not is_finite(reaction.delta_g_reaction):
			return _fail(OpResult.ErrorCategory.INVALID_VALUE, rid, "ΔG renseigné mais non fini")
		if reaction.delta_g_type == MetabolicReaction.DeltaGType.ABSENT:
			return _fail(OpResult.ErrorCategory.INVALID_CONFIG, rid, "ΔG renseigné sans delta_g_type")
		if reaction.delta_g_type == MetabolicReaction.DeltaGType.CONDITIONAL:
			if not has_conditions:
				return _fail(OpResult.ErrorCategory.INVALID_CONFIG, rid, "ΔG CONDITIONAL sans delta_g_conditions")
			if reaction.energie_attribuee_par_UR > 0.0 and reaction.delta_g_reaction >= 0.0:
				return _fail(OpResult.ErrorCategory.INVALID_CONFIG, rid, "ΔG CONDITIONAL non négatif avec énergie attribuée > 0")
		else:
			if has_conditions:
				return _fail(OpResult.ErrorCategory.INVALID_CONFIG, rid, "delta_g_conditions renseignées pour un ΔG STANDARD_BIOCHEMICAL")
	else:
		if reaction.delta_g_type != MetabolicReaction.DeltaGType.ABSENT:
			return _fail(OpResult.ErrorCategory.INVALID_CONFIG, rid, "delta_g_type renseigné sans ΔG")
		if has_conditions:
			return _fail(OpResult.ErrorCategory.INVALID_CONFIG, rid, "delta_g_conditions renseignées sans ΔG")
	return OpResult.ok_empty()


# Solde net par substance : produit − réactif. Rejet si tous les soldes sont nuls et énergie > 0 (01 §5.1).
func _check_net_balance(reaction: MetabolicReaction) -> OpResult:
	var net: Dictionary = {}
	for entry in reaction.reactants:
		net[entry[0]] = float(net.get(entry[0], 0.0)) - float(entry[1])
	for entry in reaction.products:
		net[entry[0]] = float(net.get(entry[0], 0.0)) + float(entry[1])
	var all_zero: bool = true
	for key in net:
		if float(net[key]) != 0.0:
			all_zero = false
			break
	if all_zero and reaction.energie_attribuee_par_UR > 0.0:
		return _fail(OpResult.ErrorCategory.INVALID_CONFIG, reaction.reaction_id, "soldes nets tous nuls avec énergie attribuée > 0 (énergie sans transformation nette)")
	return OpResult.ok_empty()
