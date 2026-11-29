From LeanImport Require Import Lean.

(* A library of row X-lazy-second-leaf of the Rocq ids (README.md, "Rocq ids", item 9): it loads ids_order_saved_m1
   and ids_order_saved_mf, which records the key conflict of RLIN.Wm on RLIN.Wm.f and RLIN.Wm.g, imports the start of
   dumps/lean434/ids_wm_gp.ndjson (Nat and RLIN.Wm, duplicates it skips: its first leaf holds the record), then a
   second import without lazy mode refuses RLIN.Wm.g, in projection form (line 66), when it saves it;
   ids_order_saved_wl is its twin. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_saved_wln_require_a.log" From Test Require ids_order_saved_m1.
Redirect "ids_order_saved_wln_require_f.log" From Test Require ids_order_saved_mf.
Redirect "ids_order_saved_wln_a.log" Lean Import "../dumps/lean434/ids_wm_gp.ndjson" 1 61.
Redirect "ids_order_saved_wln.log" Lean Import "../dumps/lean434/ids_wm_gp.ndjson" 61 67.
