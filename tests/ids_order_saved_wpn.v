From LeanImport Require Import Lean.

(* A library of row X-lazy-later of the Rocq ids (README.md, "Rocq ids", item 9): it loads ids_order_saved_m1
   (RLIN.Wm, both fields keyed by name), saves RLIN.Wm.g, in projection form (dumps/lean434/ids_wm_gp.ndjson, line
   66), without lazy mode, declared at instance 0 and bound to the projection of ids_order_saved_m1, while it holds no
   key conflict, then loads ids_order_saved_mf, which records the key conflict of RLIN.Wm on RLIN.Wm.f and RLIN.Wm.g
   after that entry; ids_order_saved_wp is its twin. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_saved_wpn_require_a.log" From Test Require ids_order_saved_m1.
Redirect "ids_order_saved_wpn.log" Lean Import "../dumps/lean434/ids_wm_gp.ndjson" 1 67.
Redirect "ids_order_saved_wpn_require_f.log" From Test Require ids_order_saved_mf.
