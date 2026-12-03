From LeanImport Require Import Lean.

(* A library of row X-lazy-later-d of the Rocq ids (README.md, "Rocq ids", item 9), which never loads
   ids_order_saved_mf: it loads ids_order_saved_m1 (RLIN.Wm, both fields keyed by name) and saves RLIN.Wm.g, in
   projection form (dumps/lean434/ids_wm_gp.ndjson, line 66), under Lean Lazy Instantiation, undeclared;
   ids_order_saved_wdn is its twin. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_saved_wd_require_a.log" From Test Require ids_order_saved_m1.
Set Lean Lazy Instantiation.
Redirect "ids_order_saved_wd.log" Lean Import "../dumps/lean434/ids_wm_gp.ndjson" 1 67.
Unset Lean Lazy Instantiation.
