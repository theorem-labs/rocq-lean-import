From LeanImport Require Import Lean.

(* Row X-lazy-second-leaf of the Rocq ids (README.md, "Rocq ids", item 9), without lazy mode, the twin of
   tests/ids_order_reload_wl.v: ids_order_saved_wln refused RLIN.Wm.g when it saved it, so the export that uses it
   (dumps/lean434/ids_wm_gp.ndjson, line 69, RLIN.useWmgp) is refused: no entry RLIN.Wm.g was saved. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_reload_wln_require_a.log" From Test Require ids_order_saved_m1.
Redirect "ids_order_reload_wln_require_f.log" From Test Require ids_order_saved_mf.
Redirect "ids_order_reload_wln_require_l.log" From Test Require ids_order_saved_wln.
Redirect "ids_order_reload_wln.log" Lean Import "../dumps/lean434/ids_wm_gp.ndjson" 67.
Redirect "ids_order_reload_wln_map.log" Lean Print Ids.
