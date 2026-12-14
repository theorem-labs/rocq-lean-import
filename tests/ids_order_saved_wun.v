From LeanImport Require Import Lean.

(* A library of row X-lazy-failed of the Rocq ids (README.md, "Rocq ids", item 9): it loads ids_order_saved_m1 and
   ids_order_saved_mf (the key conflict of RLIN.Wm on RLIN.Wm.f and RLIN.Wm.g), then imports without lazy mode the
   whole of dumps/lean434/ids_wm_gp.ndjson: the key conflict refuses RLIN.Wm.g (line 66), and RLIN.useWmgp (line 69)
   is refused, RLIN.Wm.g missing; ids_order_saved_wu is its twin. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_saved_wun_require_a.log" From Test Require ids_order_saved_m1.
Redirect "ids_order_saved_wun_require_f.log" From Test Require ids_order_saved_mf.
Redirect "ids_order_saved_wun.log" Lean Import "../dumps/lean434/ids_wm_gp.ndjson".
