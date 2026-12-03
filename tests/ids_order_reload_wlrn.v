From LeanImport Require Import Lean.

(* Row X-lazy-dup of the Rocq ids (README.md, "Rocq ids", item 9): this module, without lazy mode, loads
   ids_order_saved_m1, ids_order_saved_mf and ids_order_saved_wln, then imports dumps/lean434/ids_wm_gp.ndjson, whose
   line 66 is RLIN.Wm.g. ids_order_saved_wln refused RLIN.Wm.g and saved no entry of it, so the line is declared and
   refused by the key conflict of RLIN.Wm; tests/ids_order_reload_wlr.v is its twin, with the lazy library. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_reload_wlrn_require_a.log" From Test Require ids_order_saved_m1.
Redirect "ids_order_reload_wlrn_require_f.log" From Test Require ids_order_saved_mf.
Redirect "ids_order_reload_wlrn_require_l.log" From Test Require ids_order_saved_wln.
Redirect "ids_order_reload_wlrn.log" Lean Import "../dumps/lean434/ids_wm_gp.ndjson" 1 67.
