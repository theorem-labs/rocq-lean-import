From LeanImport Require Import Lean.

(* Row X-lazy-failed-held of the Rocq ids (README.md, "Rocq ids", item 9): ids_order_saved_wu saved RLIN.useWmgp under
   Lean Lazy Instantiation, where without lazy mode its declaration fails (RLIN.Wm.g missing). This module holds what
   that entry lacked, the unmarked entry RLIN.Wm.g of ids_order_saved_wd (which ids_order_saved_wu's marked one does
   not replace), so the export line that uses RLIN.useWmgp (dumps/lean434/ids_wm_gp2.ndjson, line 72, RLIN.useWmgp2)
   is accepted: RLIN.useWmgp is declared here from ids_order_saved_wu's entry, and RLIN.Wm.g from
   ids_order_saved_wd's, bound to the projection of ids_order_saved_m1. In tests/ids_order_reload_wuhn.v, its twin
   without lazy mode, the library saved no entry RLIN.useWmgp, and the line is refused. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_reload_wuh_require_a.log" From Test Require ids_order_saved_m1.
Redirect "ids_order_reload_wuh_require_f.log" From Test Require ids_order_saved_mf.
Redirect "ids_order_reload_wuh_require_d.log" From Test Require ids_order_saved_wd.
Redirect "ids_order_reload_wuh_require_u.log" From Test Require ids_order_saved_wu.
Redirect "ids_order_reload_wuh.log" Lean Import "../dumps/lean434/ids_wm_gp2.ndjson" 70.
Redirect "ids_order_reload_wuh_map.log" Lean Print Ids.
