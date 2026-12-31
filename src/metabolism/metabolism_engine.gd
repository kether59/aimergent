# AIMERGENT M1 — Moteur métabolique (03 §2.D, 03 §6 ; 05 §6.2 ; 01 T-06 à T-08).
#
# Périmètre de cette version : compute_xi_max uniquement.
# Hors périmètre : allocation concurrentielle, consommation, production, énergie, organisme, cycle.
#
# Fonctions pures : aucune modification de la cellule ni de la réaction. Aucun clamp, aucune tolérance :
# une valeur invalide ou un intermédiaire non fini produit une erreur catégorisée.
#
# Précondition : la réaction doit avoir été validée par ReactionValidator (03 §2.B). Ce moteur ne
# revalide pas l'unicité des substances dans les réactifs (interdite par le validateur, test
# test_reaction_validator.gd), ni la déclaration des substances (nécessite le registre).

class_name MetabolismEngine
extends RefCounted


## Avancement maximal ξ_max(i,r) en UR/cycle (05 §6.2).
## limite_debit = 0 -> 0 (aucune division). Sinon ξ_max = min(limite_debit, min_s Q(s) / a(s)),
## où Q(s) est le stock exploitable de s dans la cellule (0 si la clé est absente, 05 §5 point 3).
## Les produits n'entrent pas dans le calcul.
##
## Catégories d'erreur :
##   INVALID_VALUE     : réaction ou coefficient ou limite invalides ; identifiant de substance < 1.
##   INVALID_CELL      : cellule nulle.
##   INVALID_CONFIG    : aucun réactif ; entrée de réactif mal formée.
##   INVALID_TYPE      : identifiant de substance non entier ; coefficient non numérique.
##   INVARIANT_VIOLATION : stock enregistré dans la cellule négatif, NaN ou infini (jamais corrigé).
##   NUMERIC_OVERFLOW  : quotient Q / a non fini.
func compute_xi_max(reaction: MetabolicReaction, cell: Cell) -> OpResult:
	if reaction == null:
		return OpResult.error(OpResult.ErrorCategory.INVALID_VALUE, "réaction nulle")
	if cell == null:
		return OpResult.error(OpResult.ErrorCategory.INVALID_CELL, "cellule nulle")
	var rid: int = reaction.reaction_id

	if not is_finite(reaction.limite_debit) or reaction.limite_debit < 0.0:
		return OpResult.error(OpResult.ErrorCategory.INVALID_VALUE, "limite_debit non finie ou négative (réaction %d)" % rid)
	if reaction.reactants.is_empty():
		return OpResult.error(OpResult.ErrorCategory.INVALID_CONFIG, "aucun réactif (réaction %d)" % rid)

	# Validation de forme et de valeur de chaque réactif, avant tout accès au dictionnaire de stocks.
	for entry: Variant in reaction.reactants:
		if typeof(entry) != TYPE_ARRAY or (entry as Array).size() != 2:
			return OpResult.error(OpResult.ErrorCategory.INVALID_CONFIG, "entrée de réactif mal formée (réaction %d)" % rid)
		var sid: Variant = (entry as Array)[0]
		if typeof(sid) != TYPE_INT:
			return OpResult.error(OpResult.ErrorCategory.INVALID_TYPE, "identifiant de substance non entier (réaction %d)" % rid)
		if int(sid) < 1:
			return OpResult.error(OpResult.ErrorCategory.INVALID_VALUE, "identifiant de substance inférieur à 1 (réaction %d)" % rid)
		var coef: Variant = (entry as Array)[1]
		if typeof(coef) != TYPE_FLOAT and typeof(coef) != TYPE_INT:
			return OpResult.error(OpResult.ErrorCategory.INVALID_TYPE, "coefficient non numérique (réaction %d)" % rid)
		if not is_finite(float(coef)) or float(coef) <= 0.0:
			return OpResult.error(OpResult.ErrorCategory.INVALID_VALUE, "coefficient non fini ou non strictement positif (réaction %d)" % rid)

	# Réaction inactive : aucune lecture de stock, aucune division.
	if reaction.limite_debit == 0.0:
		return OpResult.ok(0.0)

	var xi_max: float = reaction.limite_debit
	for entry: Variant in reaction.reactants:
		var sid: int = (entry as Array)[0]
		var coef: float = float((entry as Array)[1])
		# Absence de clé = 0 UQS (05 §5 point 3). Un stock enregistré corrompu n'est jamais ramené à zéro.
		var stock: float = float(cell.substances.get(sid, 0.0))
		if not is_finite(stock) or stock < 0.0:
			return OpResult.error(OpResult.ErrorCategory.INVARIANT_VIOLATION, "stock enregistré invalide (substance %d, réaction %d)" % [sid, rid])
		var reading: OpResult = EnvironmentGrid.read_stock(stock)
		if reading.is_error():
			# Non atteignable après la vérification ci-dessus ; erreur explicite, sans propager INVALID_VALUE.
			return OpResult.error(OpResult.ErrorCategory.INVARIANT_VIOLATION, "lecture de stock refusée (substance %d, réaction %d)" % [sid, rid])
		var exploitable: float = (reading.get_value() as StockReading).exploitable
		var ratio: float = exploitable / coef
		if not is_finite(ratio):
			return OpResult.error(OpResult.ErrorCategory.NUMERIC_OVERFLOW, "quotient Q/a non fini (réaction %d, substance %d)" % [rid, sid])
		xi_max = minf(xi_max, ratio)
	return OpResult.ok(xi_max)
