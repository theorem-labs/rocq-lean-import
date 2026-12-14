From LeanImport Require Import Lean.

(* A library of row X-lazy-inst-f of the Rocq ids (README.md, "Rocq ids", item 9), which never loads
   ids_order_saved_m1: under Lean Lazy Instantiation it saves, undeclared, RLIN.Wm.f.{u} : Nat := Nat.zero, not in
   projection form (dumps/lean434/ids_wm_fu.ndjson, line 55), and RLIN.useWmf1 (line 58), which asks for RLIN.Wm.f at
   instance 1; ids_order_saved_wfn is its twin. *)
Set Lean Error Mode "Skip".
Set Lean Lazy Instantiation.
Redirect "ids_order_saved_wf.log" Lean Import "../dumps/lean434/ids_wm_fu.ndjson" 1 59.
Unset Lean Lazy Instantiation.
Redirect "ids_order_saved_wf_map.log" Lean Print Ids.
