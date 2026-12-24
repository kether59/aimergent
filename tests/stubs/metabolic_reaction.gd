class_name MetabolicReaction

enum DeltaGType { STANDARD_BIOCHEMICAL, CONDITIONAL }

var reaction_id: int
var reactants: Array[Tuple2] = []
var products: Array[Tuple2] = []
var delta_g_reaction: float?
var delta_g_type: DeltaGType?
var delta_g_conditions: String?
var energie_attribuee_par_UR: float
var fraction_recuperee: float
var conditions: Array[String] = []
var limite_debit: float
