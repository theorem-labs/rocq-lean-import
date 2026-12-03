From LeanImport Require Import Lean.

(* A library of row X-lazy-second-leaf of the Rocq ids (README.md, "Rocq ids", item 9): it loads ids_order_saved_m1
   and ids_order_saved_mf, which records the key conflict of RLIN.Wm on RLIN.Wm.f and RLIN.Wm.g, imports the start of
   dumps/lean434/ids_wm_gp.ndjson (Nat and RLIN.Wm, duplicates it skips: its first leaf holds the record), then a
   second import under Lean Lazy Instantiation saves RLIN.Wm.g, in projection form (line 66), undeclared, with the
   mark of the key conflict that refuses it there (the second leaf holds the entry and no record of RLIN.Wm);
   ids_order_saved_wln is its twin. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_saved_wl_require_a.log" From Test Require ids_order_saved_m1.
Redirect "ids_order_saved_wl_require_f.log" From Test Require ids_order_saved_mf.
Redirect "ids_order_saved_wl_a.log" Lean Import "../dumps/lean434/ids_wm_gp.ndjson" 1 61.
Set Lean Lazy Instantiation.
Redirect "ids_order_saved_wl.log" Lean Import "../dumps/lean434/ids_wm_gp.ndjson" 61 67.
Unset Lean Lazy Instantiation.
