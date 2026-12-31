# AIMERGENT M1 — Lecture d'un stock (02 §3.9, 03 §6 ; ADR-0002, τ = 0).
#
# Résultat pur de EnvironmentGrid.read_stock.
# Invariants : stock_real = exploitable + neutralized ; 0 ≤ exploitable ≤ stock_real ; neutralized ≥ 0.
# En M1, neutralized vaut toujours 0 (décision τ-01 : neutralisation désactivée).

class_name StockReading
extends RefCounted

## Quantité comptable reçue (UQS, finie, ≥ 0).
var stock_real: float = 0.0
## Quantité utilisée par le calcul d'avancement et par l'allocation (UQS).
var exploitable: float = 0.0
## Quantité présente mais non prise en compte pendant le cycle (UQS). Toujours 0 en M1.
var neutralized: float = 0.0


func _init(p_stock_real: float = 0.0, p_exploitable: float = 0.0, p_neutralized: float = 0.0) -> void:
	stock_real = p_stock_real
	exploitable = p_exploitable
	neutralized = p_neutralized
