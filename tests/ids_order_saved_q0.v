From LeanImport Require Import Lean.

(* A library of row X-lazy-require-0 of the Rocq ids (README.md, "Rocq ids", item 9): under Lean Lazy Instantiation
   it saves RLIN.Wk undeclared (ids_wk_a.ndjson), its field keyed by name, then loads ids_order_saved_wkv, whose entry
   RLIN.Wk.v is not in projection form: the conflict it records exempts instance 0 of RLIN.Wk, which it never
   declares. tests/ids_order_reload_q0.v loads it. *)
Set Lean Error Mode "Skip".
Set Lean Lazy Instantiation.
Redirect "ids_order_saved_q0_a.log" Lean Import "../dumps/lean434/ids_wk_a.ndjson".
Unset Lean Lazy Instantiation.
Redirect "ids_order_saved_q0_require.log" From Test Require ids_order_saved_wkv.
Redirect "ids_order_saved_q0_map.log" Lean Print Ids.
