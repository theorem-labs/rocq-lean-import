From LeanImport Require Import Lean.

(* A library of row X-require-exempt of the Rocq ids (README.md, "Rocq ids", item 9), which loads neither
   ids_order_saved_m1 nor ids_order_saved_mf: it imports Nat from dumps/lean434/ids_wm_fg.ndjson (lines 1-51), then
   its line 57, RLIN.Wm.g : Nat := Nat.zero, not in projection form, and no RLIN.Wm; RLIN.Wm.g is declared at
   instance 0. ids_order_saved_mgl is its lazy twin. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_saved_mg_a.log" Lean Import "../dumps/lean434/ids_wm_fg.ndjson" 1 52.
Redirect "ids_order_saved_mg.log" Lean Import "../dumps/lean434/ids_wm_fg.ndjson" 56 58.
Redirect "ids_order_saved_mg_map.log" Lean Print Ids.
