From LeanImport Require Import Lean.

(* Row X-lazy-dup of the Rocq ids (README.md, "Rocq ids", item 9), the twin of tests/ids_order_wl2.v without lazy
   mode: after ids_order_saved_m1 and ids_order_saved_mf, its import of RLIN.Wm.g (dumps/lean434/ids_wm_gp.ndjson,
   line 66) is refused by the key conflict of RLIN.Wm. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_wl2n_require_a.log" From Test Require ids_order_saved_m1.
Redirect "ids_order_wl2n_require_f.log" From Test Require ids_order_saved_mf.
Redirect "ids_order_wl2n.log" Lean Import "../dumps/lean434/ids_wm_gp.ndjson" 61 67.
