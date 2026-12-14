From LeanImport Require Import Lean.

(* Row X-lazy-kept-out of the Rocq ids (README.md, "Rocq ids", item 9), the twin of tests/ids_order_reload_wko.v
   without lazy mode: this module loads ids_order_saved_m1, ids_order_saved_m2, ids_order_saved_mf, then
   ids_order_saved_wkon, which saved no entry RLIN.Wm.f, and whose leaf brings its record of RLIN.Wm. So the record
   stays ids_order_saved_wkon's, the Require warns of no entry of ids_order_saved_wkon, and RLIN.Wm.f stays
   ids_order_saved_mf's. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_reload_wkon_require_1.log" From Test Require ids_order_saved_m1.
Redirect "ids_order_reload_wkon_require_2.log" From Test Require ids_order_saved_m2.
Redirect "ids_order_reload_wkon_require_f.log" From Test Require ids_order_saved_mf.
Redirect "ids_order_reload_wkon_require_k.log" From Test Require ids_order_saved_wkon.
Redirect "ids_order_reload_wkon_map.log" Lean Print Ids.
