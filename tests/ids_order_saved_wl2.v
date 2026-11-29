From LeanImport Require Import Lean.

(* A library of row X-lazy-dup of the Rocq ids (README.md, "Rocq ids", item 9): it loads ids_order_saved_m1 and
   ids_order_saved_mf (the key conflict of RLIN.Wm) and imports RLIN.Wm.g (dumps/lean434/ids_wm_gp.ndjson, line 66)
   three times: under Lean Lazy Instantiation it saves the entry, marked, then skips the line as a duplicate ("already
   declared earlier in the export"), lazy mode saving it marked again otherwise; without lazy mode the third import
   refuses it, as ids_order_saved_wl2n, its twin without lazy mode, refuses each. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_saved_wl2_require_a.log" From Test Require ids_order_saved_m1.
Redirect "ids_order_saved_wl2_require_f.log" From Test Require ids_order_saved_mf.
Set Lean Lazy Instantiation.
Redirect "ids_order_saved_wl2_1.log" Lean Import "../dumps/lean434/ids_wm_gp.ndjson" 61 67.
Redirect "ids_order_saved_wl2_2.log" Lean Import "../dumps/lean434/ids_wm_gp.ndjson" 61 67.
Unset Lean Lazy Instantiation.
Redirect "ids_order_saved_wl2.log" Lean Import "../dumps/lean434/ids_wm_gp.ndjson" 61 67.
