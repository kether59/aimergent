# AIMERGENT M1 — Tests du recalage numérique de ResourceAllocator (M-B.2 ; 03 §2.E ; 05 §6.5 ; 01 §9.3).
# Convention : expose `run_test(t: TestHarness)` et `expected_assertions()`.
#
# Contrats testés :
#   - reduce_factor(f) < f pour tout f > 0 (flottant normal : multiplication ; subnormal : soustraction de 2^-1074) ;
#   - pass_bound = max sur les couples (cellule, substance) de (2 × N + 4), N = nombre de réactifs touchant le couple ;
#   - _resolve_bounded(requests, cells, max_passes) : seule voie de test de la borne ; resolve_concurrent appelle
#     _resolve_bounded avec pass_bound. Dépassement après la borne : INVARIANT_VIOLATION, jamais un succès.
#   - toute sortie réussie vérifie exactement C_total ≤ Q.
# Les constantes 2^-52 et 2^-1074 sont calculées à l'exécution (le parseur Godot 4.8 aplatit les littéraux subnormaux).

class_name TestRecalage
extends RefCounted

const STEP: float = 2.220446049250313e-16


func _req(org: int, rid: int, cell: int, xi: float, pairs: Array) -> ReactionRequest:
	var req := ReactionRequest.new(org, rid, cell, xi)
	for p in pairs:
		req.reactants.append(ReactantDemand.new(p[0], p[1], xi * p[1]))
	return req


func _reqs(list: Array) -> Array[ReactionRequest]:
	var out: Array[ReactionRequest] = []
	for r in list:
		out.append(r)
	return out


func _cells(list: Array) -> Array[Cell]:
	var out: Array[Cell] = []
	for c in list:
		out.append(c)
	return out


func _cell(cell_id: int, stocks: Dictionary) -> Cell:
	var c := Cell.new(cell_id)
	for key in stocks:
		c.substances[key] = stocks[key]
	return c


func _result(r: OpResult) -> AllocationResult:
	if r.is_error():
		return null
	return r.get_value() as AllocationResult


func _consumed(res: AllocationResult, cell: int, sid: int) -> float:
	return res.consumed_by_cell[cell].get(sid, NAN)


# Cas réel à deux passes de recalage (trial 3275 d'une campagne seed 11) : 4 demandes, 2 substances.
func _two_pass_requests(required_garbage: bool) -> Array[ReactionRequest]:
	var reqs: Array[ReactionRequest] = []
	var specs: Array = [
		[1, 49.403842926025391, 1, 0.17853207886219025],
		[2, 55.790763854980469, 2, 0.94984531402587891],
		[3, 34.13079833984375, 1, 19.183139801025391],
		[4, 75.632507324218750, 1, 18.579778671264648],
	]
	for s in specs:
		var req := ReactionRequest.new(s[0], s[0], 0, s[1])
		var garbage: float = 999.0 if required_garbage else s[1] * s[3]
		req.reactants.append(ReactantDemand.new(s[2], s[3], garbage))
		reqs.append(req)
	return reqs


func _two_pass_cell() -> Cell:
	return _cell(0, {1: 0.04303303107231962, 2: 1.5499642593540661})


func run_test(t: TestHarness) -> void:
	var alloc := ResourceAllocator.new()

	# 1. reduce_factor : progression stricte pour des flottants normaux (multiplication par (1 - 2^-52)).
	var two_minus_53: float = pow(2.0, -53.0)
	var samples: Array = [1.0, 0.5, 0.3, 1.0 - two_minus_53, 1e-300, pow(2.0, -1022.0), pow(2.0, -1021.0), 1.7976931348623157e308]
	for f in samples:
		t.ok(ResourceAllocator.reduce_factor(f) < f, "progression stricte (normal) : " + var_to_str(f))

	# 2. reduce_factor(0) = 0 : aucune réduction possible ni nécessaire.
	t.eq(ResourceAllocator.reduce_factor(0.0), 0.0, "facteur nul : reste nul")

	# 3. Subnormaux : la multiplication ne progresse pas ; la soustraction de 2^-1074 décroît exactement d'un pas.
	var min_sub: float = pow(2.0, -1074.0)
	t.ok(ResourceAllocator.reduce_factor(min_sub) < min_sub and ResourceAllocator.reduce_factor(min_sub) >= 0.0, "subnormal minimal : progression stricte, non négatif")
	var three_sub: float = 3.0 * min_sub
	t.ok(ResourceAllocator.reduce_factor(three_sub) == 2.0 * min_sub, "subnormal 3·2^-1074 : décrément exact d'un pas")

	# 4. Suite de réductions depuis 1 : strictement décroissante sur 100 pas.
	var f_seq: float = 1.0
	var strict: bool = true
	for i in 100:
		var nxt: float = ResourceAllocator.reduce_factor(f_seq)
		if not (nxt < f_seq):
			strict = false
		f_seq = nxt
	t.ok(strict, "suite de 100 réductions strictement décroissante")

	# 5. pass_bound : 2 × N + 4 sur le couple le plus sollicité.
	var one_req: Array[ReactionRequest] = _reqs([_req(1, 1, 0, 1.0, [[1, 1.0]])])
	t.eq(ResourceAllocator.pass_bound(one_req), 6, "borne : un réactif (N = 1) = 6")
	var two_req: Array[ReactionRequest] = _reqs([_req(1, 1, 0, 1.0, [[1, 1.0]]), _req(2, 2, 0, 1.0, [[1, 1.0]])])
	t.eq(ResourceAllocator.pass_bound(two_req), 8, "borne : deux réactifs sur A (N = 2) = 8")

	# 6. Cas minimal (xi = 0.3, coefficient = 0.1, Q = D × (1 - 2^-52)) : une réduction suffit.
	var d_min: float = 0.3 * 0.1
	var stock_min: float = d_min * (1.0 - STEP)
	var min_req: Array[ReactionRequest] = _reqs([_req(1, 1, 0, 0.3, [[1, 0.1]])])
	var r6a: OpResult = alloc._resolve_bounded(min_req, _cells([_cell(0, {1: stock_min})]), 0)
	t.ok(r6a.is_error(), "dépassement persistant après borne 0 : erreur")
	t.eq(r6a.get_error_category(), OpResult.ErrorCategory.INVARIANT_VIOLATION, "dépassement persistant : INVARIANT_VIOLATION")
	var r6b: AllocationResult = _result(alloc._resolve_bounded(min_req, _cells([_cell(0, {1: stock_min})]), 1))
	t.ok(r6b != null and _consumed(r6b, 0, 1) <= stock_min, "une réduction suffit : consommation ≤ stock exact")

	# 7. Cas à deux passes : borne 1 insuffisante, borne 2 suffisante ; invariant vérifié sur les deux substances.
	var r7a: OpResult = alloc._resolve_bounded(_two_pass_requests(false), _cells([_two_pass_cell()]), 1)
	t.ok(r7a.is_error(), "cas à deux passes : borne 1 refusée")
	t.eq(r7a.get_error_category(), OpResult.ErrorCategory.INVARIANT_VIOLATION, "cas à deux passes : catégorie INVARIANT_VIOLATION")
	var r7b: AllocationResult = _result(alloc._resolve_bounded(_two_pass_requests(false), _cells([_two_pass_cell()]), 2))
	t.ok(r7b != null, "cas à deux passes : borne 2 acceptée")
	t.ok(r7b != null and _consumed(r7b, 0, 1) <= 0.04303303107231962, "cas à deux passes : C(A) ≤ Q(A) exact")
	t.ok(r7b != null and _consumed(r7b, 0, 2) <= 1.5499642593540661, "cas à deux passes : C(B) ≤ Q(B) exact")

	# 8. Isolation : une substance corrigée n'affecte pas l'autre (organismes et substances indépendants).
	var iso_cell: Cell = _cell(0, {1: stock_min, 2: 5.0})
	var iso_reqs: Array[ReactionRequest] = _reqs([_req(1, 1, 0, 0.3, [[1, 0.1]]), _req(2, 2, 0, 1.0, [[2, 1.0]])])
	var r8: AllocationResult = _result(alloc._resolve_bounded(iso_reqs, _cells([iso_cell]), 1))
	var ref_b: AllocationResult = _result(alloc._resolve_bounded(_reqs([_req(2, 2, 0, 1.0, [[2, 1.0]])]), _cells([_cell(0, {2: 5.0})]), 1))
	t.ok(r8 != null and ref_b != null, "isolation : deux substances, une corrigée : succès")
	t.ok(r8 != null and ref_b != null and _consumed(r8, 0, 2) == _consumed(ref_b, 0, 2), "isolation : consommation de B identique à la référence seule")

	# 9. Déterminisme : ordre inverse des demandes, résultats identiques bit à bit.
	var fwd: AllocationResult = _result(alloc.resolve_concurrent(_two_pass_requests(false), _cells([_two_pass_cell()])))
	var rev_list: Array[ReactionRequest] = _two_pass_requests(false)
	rev_list.reverse()
	var rev: AllocationResult = _result(alloc.resolve_concurrent(rev_list, _cells([_two_pass_cell()])))
	t.ok(fwd != null and rev != null and fwd.allocations[0].xi_effective == rev.allocations[0].xi_effective, "ordre inverse : xi identiques")
	t.ok(fwd != null and rev != null and _consumed(fwd, 0, 1) == _consumed(rev, 0, 1), "ordre inverse : consommation identique")

	# 10. required_quantity seul modifié : allocation identique (option c).
	var with_req: AllocationResult = _result(alloc.resolve_concurrent(_two_pass_requests(false), _cells([_two_pass_cell()])))
	var garbage_req: AllocationResult = _result(alloc.resolve_concurrent(_two_pass_requests(true), _cells([_two_pass_cell()])))
	t.ok(with_req != null and garbage_req != null and _consumed(with_req, 0, 1) == _consumed(garbage_req, 0, 1), "required_quantity modifié seul : allocation inchangée")

	# 11. Stocks non modifiés après recalage.
	var cell_keep: Cell = _two_pass_cell()
	var before: Dictionary = cell_keep.substances.duplicate()
	alloc.resolve_concurrent(_two_pass_requests(false), _cells([cell_keep]))
	t.ok(cell_keep.substances == before, "recalage : stocks inchangés")

	# 12. Cas de facteurs limites (05 §6.3) : f = 0, f = 1, f proche de 0,5, f très petit, f subnormal.
	var r12a: AllocationResult = _result(alloc.resolve_concurrent(_reqs([_req(1, 1, 0, 0.3, [[1, 0.1]])]), _cells([_cell(0, {1: 0.0})])))
	t.ok(r12a != null and _consumed(r12a, 0, 1) == 0.0, "f = 0 : consommation nulle")
	t.ok(r12a != null and r12a.allocations[0].xi_effective == 0.0, "f = 0 : avancement nul")
	var r12b: AllocationResult = _result(alloc.resolve_concurrent(_reqs([_req(1, 1, 0, 0.3, [[1, 0.1]])]), _cells([_cell(0, {1: d_min})])))
	t.ok(r12b != null and _consumed(r12b, 0, 1) <= d_min, "f = 1 : consommation ≤ stock")
	t.ok(r12b != null and r12b.allocations[0].xi_effective == 0.3, "f = 1 : avancement = xi_max")
	var r12c: AllocationResult = _result(alloc.resolve_concurrent(_reqs([_req(1, 1, 0, 0.3, [[1, 0.2]])]), _cells([_cell(0, {1: 0.03})])))
	t.ok(r12c != null and _consumed(r12c, 0, 1) <= 0.03, "f proche de 0,5 : consommation ≤ stock")
	var r12d: AllocationResult = _result(alloc.resolve_concurrent(_reqs([_req(1, 1, 0, 1.0, [[1, 1.0]])]), _cells([_cell(0, {1: pow(10.0, -300.0)})])))
	t.ok(r12d != null and _consumed(r12d, 0, 1) <= pow(10.0, -300.0), "f très petit (1e-300) : consommation ≤ stock")
	var sub_stock: float = pow(10.0, -320.0)
	var r12e: AllocationResult = _result(alloc.resolve_concurrent(_reqs([_req(1, 1, 0, 1.0, [[1, 1.0]])]), _cells([_cell(0, {1: sub_stock})])))
	t.ok(r12e != null and _consumed(r12e, 0, 1) <= sub_stock, "f subnormal : consommation ≤ stock")

	# 13. Campagne déterministe : toute sortie réussie vérifie exactement C_total ≤ Q.
	var rng := RandomNumberGenerator.new()
	rng.seed = 20260101
	var errors: int = 0
	var violations: int = 0
	for trial in 1000:
		var nsub: int = rng.randi_range(1, 3)
		var cell := Cell.new(0)
		for s in nsub:
			cell.substances[s + 1] = pow(10.0, rng.randf_range(-3.0, 4.0))
		var reqs: Array[ReactionRequest] = []
		for r in rng.randi_range(1, 4):
			var xi: float = pow(10.0, rng.randf_range(-3.0, 3.0))
			var req := ReactionRequest.new(r + 1, r + 1, 0, xi)
			var used: Dictionary = {}
			for j in rng.randi_range(1, nsub):
				var sid: int = rng.randi_range(1, nsub)
				if used.has(sid):
					continue
				used[sid] = true
				var coef: float = pow(10.0, rng.randf_range(-2.0, 2.0))
				req.reactants.append(ReactantDemand.new(sid, coef, xi * coef))
			reqs.append(req)
		var out: OpResult = alloc.resolve_concurrent(reqs, [cell])
		if out.is_error():
			errors += 1
			continue
		var res: AllocationResult = out.get_value()
		for sid in cell.substances:
			if _consumed(res, 0, sid) > cell.substances[sid]:
				violations += 1
	t.eq(errors, 0, "campagne 1000 cas : aucune erreur")
	t.eq(violations, 0, "campagne 1000 cas : aucun dépassement C_total > Q")


func expected_assertions() -> int:
	return 37
