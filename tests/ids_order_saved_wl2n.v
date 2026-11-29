From LeanImport Require Import Lean.

(* A library of row X-lazy-dup of the Rocq ids (README.md, "Rocq ids", item 9), the twin of ids_order_saved_wl2
   without lazy mode: after ids_order_saved_m1 and ids_order_saved_mf, each of its three imports of RLIN.Wm.g
   (dumps/lean434/ids_wm_gp.ndjson, line 66) is refused by the key conflict of RLIN.Wm. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_saved_wl2n_require_a.log" From Test Require ids_order_saved_m1.
Redirect "ids_order_saved_wl2n_require_f.log" From Test Require ids_order_saved_mf.
Redirect "ids_order_saved_wl2n_1.log" Lean Import "../dumps/lean434/ids_wm_gp.ndjson" 61 67.
Redirect "ids_order_saved_wl2n_2.log" Lean Import "../dumps/lean434/ids_wm_gp.ndjson" 61 67.
Redirect "ids_order_saved_wl2n.log" Lean Import "../dumps/lean434/ids_wm_gp.ndjson" 61 67.
