/- dumps/lean434/ids_ws_s.ndjson (root RLIN.Ws), ids_ws_x.ndjson (roots RLIN.Ws.x, RLIN.useWsx, whose closure does
   not reach RLIN.Ws) and ids_ws_b.ndjson (root RLIN.useWs): RLIN.Ws is a record at instance 1 only (its field is
   relevant at instance 0). -/
inductive RLIN.Ws.{u} (α : Sort u) : Prop
  | mk (x : α)
def RLIN.Ws.x.{u} (α : Sort u) : Nat := 0
theorem RLIN.useWsx : RLIN.Ws.x.{0} True = 0 := rfl
axiom RLIN.useWs : RLIN.Ws.{0} True → Nat
