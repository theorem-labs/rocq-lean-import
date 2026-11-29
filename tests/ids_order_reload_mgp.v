From LeanImport Require Import Lean.

(* Row X-require-exempt-own of the Rocq ids (README.md, "Rocq ids", item 9), without lazy mode: as
   tests/ids_order_reload_mgpl.v, after ids_order_saved_m1 and ids_order_saved_mf record the key conflict of RLIN.Wm
   on RLIN.Wm.f and RLIN.Wm.g, this module's entry RLIN.Wm.g (dumps/lean434/ids_wm_gp.ndjson, line 66) is refused
   when it is saved, and after ids_order_saved_mf2 meets the conflict again, the export that uses RLIN.Wm.g at
   instance 0 (line 69, RLIN.useWmgp) is refused too: no entry RLIN.Wm.g was saved. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_reload_mgp_require_a.log" From Test Require ids_order_saved_m1.
Redirect "ids_order_reload_mgp_require_f.log" From Test Require ids_order_saved_mf.
Redirect "ids_order_reload_mgp_g.log" Lean Import "../dumps/lean434/ids_wm_gp.ndjson" 1 67.
Redirect "ids_order_reload_mgp_require_f2.log" From Test Require ids_order_saved_mf2.
Redirect "ids_order_reload_mgp.log" Lean Import "../dumps/lean434/ids_wm_gp.ndjson" 67.
Redirect "ids_order_reload_mgp_map.log" Lean Print Ids.
