/- dumps/lean434/ids_wu_a.ndjson (root RLIN.Wu) and ids_wu_b.ndjson: ids_wu_a's lines, then the lines of
   RLIN.WuH.v, renamed RLIN.Wu.v (a definition that is not in projection form, which Lean cannot declare beside the
   structure's own projection function), and of RLIN.useWu, which uses RLIN.Wu at instance 1
   (dumps/lean434/README.md). -/
structure RLIN.Wu.{u} (α : Sort u) : Type where
  v : Nat
def RLIN.WuH.v.{u} (α : Sort u) : Nat := 0
axiom RLIN.useWu : RLIN.Wu.{0} True → Nat
