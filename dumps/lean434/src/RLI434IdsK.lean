/- The inductive type RLIN.K of dumps/lean434/ids.ndjson (rows K-ctor, K-rec, K-anon, K-name of the Rocq ids):
   its lines are this export's, with the field binders renamed mkZ to mk, recZ to rec and anonZ to the anonymous
   name (name 0), which no Lean source can write (dumps/lean434/README.md, the row of ids.ndjson). -/
inductive RLIN.K
  | mk (mkZ recZ anonZ x : Nat)
