From LeanImport Require Import Lean.

(* A library of row X-require-exempt of the Rocq ids (README.md, "Rocq ids", item 9): ids_order_saved_mg under Lean
   Lazy Instantiation, which loads neither ids_order_saved_m1 nor ids_order_saved_mf: it saves Nat and RLIN.Wm.g :
   Nat := Nat.zero, not in projection form, from dumps/lean434/ids_wm_fg.ndjson (lines 1-51 and 57), undeclared. *)
Set Lean Error Mode "Skip".
Set Lean Lazy Instantiation.
Redirect "ids_order_saved_mgl_a.log" Lean Import "../dumps/lean434/ids_wm_fg.ndjson" 1 52.
Redirect "ids_order_saved_mgl.log" Lean Import "../dumps/lean434/ids_wm_fg.ndjson" 56 58.
Unset Lean Lazy Instantiation.
Redirect "ids_order_saved_mgl_map.log" Lean Print Ids.
