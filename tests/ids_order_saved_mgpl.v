From LeanImport Require Import Lean.

(* A library of row X-require-exempt-leaf of the Rocq ids (README.md, "Rocq ids", item 9): it loads ids_order_saved_m1
   and ids_order_saved_mf, which records the key conflict of RLIN.Wm on RLIN.Wm.f and RLIN.Wm.g, then saves, under
   Lean Lazy Instantiation, its own entry RLIN.Wm.g, in projection form (dumps/lean434/ids_wm_gp.ndjson, line 66),
   undeclared and marked: the key conflict refuses it there, as without lazy mode the import refuses it. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_saved_mgpl_require_a.log" From Test Require ids_order_saved_m1.
Redirect "ids_order_saved_mgpl_require_f.log" From Test Require ids_order_saved_mf.
Set Lean Lazy Instantiation.
Redirect "ids_order_saved_mgpl.log" Lean Import "../dumps/lean434/ids_wm_gp.ndjson" 1 67.
Unset Lean Lazy Instantiation.
Redirect "ids_order_saved_mgpl_map.log" Lean Print Ids.
