From LeanImport Require Import Lean.

(* Row X-lazy-failed of the Rocq ids (README.md, "Rocq ids", item 9), an entry whose declaration failed where it was
   saved: ids_order_saved_wu saved RLIN.useWmgp under Lean Lazy Instantiation, where without lazy mode its declaration
   fails (RLIN.Wm.g missing). This module loads it after ids_order_saved_m1 and ids_order_saved_mf; the export line of
   RLIN.useWmgp (dumps/lean434/ids_wm_gp.ndjson, line 69) is then skipped as a duplicate, where in
   tests/ids_order_reload_wun.v, its twin without lazy mode, it is refused. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_reload_wu_require_a.log" From Test Require ids_order_saved_m1.
Redirect "ids_order_reload_wu_require_f.log" From Test Require ids_order_saved_mf.
Redirect "ids_order_reload_wu_require_u.log" From Test Require ids_order_saved_wu.
Redirect "ids_order_reload_wu.log" Lean Import "../dumps/lean434/ids_wm_gp.ndjson" 67.
