From LeanImport Require Import Lean.

(* A library of row X-lazy-failed of the Rocq ids (README.md, "Rocq ids", item 9): it loads ids_order_saved_m1 and
   ids_order_saved_mf (the key conflict of RLIN.Wm on RLIN.Wm.f and RLIN.Wm.g), then imports under Lean Lazy
   Instantiation the whole of dumps/lean434/ids_wm_gp.ndjson: RLIN.Wm.g (line 66), marked, and RLIN.useWmgp (line 69),
   not marked, both saved undeclared; ids_order_saved_wun is its twin. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_saved_wu_require_a.log" From Test Require ids_order_saved_m1.
Redirect "ids_order_saved_wu_require_f.log" From Test Require ids_order_saved_mf.
Set Lean Lazy Instantiation.
Redirect "ids_order_saved_wu.log" Lean Import "../dumps/lean434/ids_wm_gp.ndjson".
Unset Lean Lazy Instantiation.
