/- dumps/lean434/ids_use_p.ndjson (root RLIN.useP) and ids_use_p2.ndjson (root RLIN.useP2): RLINP is the one of
   RLI434Ids.lean. -/
structure RLINP where
  x : Nat
def RLIN.useP (p : RLINP) : Nat := p.x
def RLIN.useP2 : Nat := RLIN.useP ⟨0⟩
