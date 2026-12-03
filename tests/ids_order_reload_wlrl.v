From LeanImport Require Import Lean.

(* Row X-lazy-dup of the Rocq ids (README.md, "Rocq ids", item 9), with a lazy import: this module loads
   ids_order_saved_m1, ids_order_saved_mf and ids_order_saved_wl, then imports dumps/lean434/ids_wm_gp.ndjson under
   Lean Lazy Instantiation: the lazy import keeps the skip of line 66, a duplicate of ids_order_saved_wl's marked
   entry RLIN.Wm.g (item 9 claims parity only for an import without lazy mode). Either way the module holds a marked
   RLIN.Wm.g, so the export that then uses it, without lazy mode (line 69, RLIN.useWmgp), is refused;
   tests/ids_order_reload_wlrln.v is its twin. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_reload_wlrl_require_a.log" From Test Require ids_order_saved_m1.
Redirect "ids_order_reload_wlrl_require_f.log" From Test Require ids_order_saved_mf.
Redirect "ids_order_reload_wlrl_require_l.log" From Test Require ids_order_saved_wl.
Set Lean Lazy Instantiation.
Redirect "ids_order_reload_wlrl_g.log" Lean Import "../dumps/lean434/ids_wm_gp.ndjson" 1 67.
Unset Lean Lazy Instantiation.
Redirect "ids_order_reload_wlrl.log" Lean Import "../dumps/lean434/ids_wm_gp.ndjson" 67.
