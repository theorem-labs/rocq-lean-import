/- dumps/lean434/ids_wk_b.ndjson (roots RLIN.Wk, RLIN.Wk.v, RLIN.useWk, in this order): RLIN.Wk.v is not in
   projection form, and RLIN.useWk uses RLIN.Wk at instance 1. -/
inductive RLIN.Wk.{u} (α : Sort u)
  | mk (v : Nat)
def RLIN.Wk.v.{u} (α : Sort u) : Nat := 0
axiom RLIN.useWk : RLIN.Wk.{0} True → Nat
