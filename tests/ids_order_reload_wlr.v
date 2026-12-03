From LeanImport Require Import Lean.

(* Row X-lazy-dup of the Rocq ids (README.md, "Rocq ids", item 9): this module, without lazy mode, loads
   ids_order_saved_m1, ids_order_saved_mf and ids_order_saved_wl, then imports dumps/lean434/ids_wm_gp.ndjson, whose
   line 66 is RLIN.Wm.g. ids_order_saved_wl saved under Lean Lazy Instantiation RLIN.Wm.g, marked: the key conflict of
   RLIN.Wm refused it there. The line is first met by that test, as without lazy mode, and refused, not skipped as a
   duplicate; tests/ids_order_reload_wlrn.v is its twin without lazy mode. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_reload_wlr_require_a.log" From Test Require ids_order_saved_m1.
Redirect "ids_order_reload_wlr_require_f.log" From Test Require ids_order_saved_mf.
Redirect "ids_order_reload_wlr_require_l.log" From Test Require ids_order_saved_wl.
Redirect "ids_order_reload_wlr.log" Lean Import "../dumps/lean434/ids_wm_gp.ndjson" 1 67.
