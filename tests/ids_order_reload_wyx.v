From LeanImport Require Import Lean.

(* Row X-lazy-two-saves of the Rocq ids (README.md, "Rocq ids", item 9), Y then X: as tests/ids_order_reload_wxy.v,
   but this module loads ids_order_saved_wl, whose entry RLIN.Wm.g is marked, before ids_order_saved_wd, whose
   unmarked entry replaces it. The export that then uses RLIN.Wm.g at instance 0 (dumps/lean434/ids_wm_gp.ndjson, line
   69, RLIN.useWmgp) is accepted, as in tests/ids_order_reload_wyxn.v, its twin without lazy mode. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_reload_wyx_require_0.log" From Test Require ids_order_saved_m1.
Redirect "ids_order_reload_wyx_require_1.log" From Test Require ids_order_saved_mf.
Redirect "ids_order_reload_wyx_require_2.log" From Test Require ids_order_saved_wl.
Redirect "ids_order_reload_wyx_require_3.log" From Test Require ids_order_saved_wd.
Redirect "ids_order_reload_wyx.log" Lean Import "../dumps/lean434/ids_wm_gp.ndjson" 67.
Redirect "ids_order_reload_wyx_map.log" Lean Print Ids.
