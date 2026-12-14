From LeanImport Require Import Lean.

(* Row X-require-exempt-own of the Rocq ids (README.md, "Rocq ids", item 9), under Lean Lazy Instantiation: loading
   ids_order_saved_m1 (RLIN.Wm, both fields keyed by name) and ids_order_saved_mf (RLIN.Wm.f, not in projection form)
   records the key conflict of RLIN.Wm on RLIN.Wm.f and RLIN.Wm.g. This module then saves, in lazy mode, its own entry
   RLIN.Wm.g, in projection form (dumps/lean434/ids_wm_gp.ndjson, line 66), undeclared and marked: the key conflict
   refuses it there, as without lazy mode the import refuses it (tests/ids_order_reload_mgp.v). Loading
   ids_order_saved_mf2, another library with an entry RLIN.Wm.f, meets the conflict again and changes no mark, so the
   export that then uses RLIN.Wm.g at instance 0 (line 69, RLIN.useWmgp) is refused, as without lazy mode. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_reload_mgpl_require_a.log" From Test Require ids_order_saved_m1.
Redirect "ids_order_reload_mgpl_require_f.log" From Test Require ids_order_saved_mf.
Set Lean Lazy Instantiation.
Redirect "ids_order_reload_mgpl_g.log" Lean Import "../dumps/lean434/ids_wm_gp.ndjson" 1 67.
Unset Lean Lazy Instantiation.
Redirect "ids_order_reload_mgpl_require_f2.log" From Test Require ids_order_saved_mf2.
Redirect "ids_order_reload_mgpl.log" Lean Import "../dumps/lean434/ids_wm_gp.ndjson" 67.
Redirect "ids_order_reload_mgpl_map.log" Lean Print Ids.
