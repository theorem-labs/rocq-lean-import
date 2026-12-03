From LeanImport Require Import Lean.

(* A library of row X-lazy-require-0-own of the Rocq ids (README.md, "Rocq ids", item 9): ids_order_saved_wkv under
   Lean Lazy Instantiation. It imports the same two ranges of dumps/lean434/ids_wk_b.ndjson, Nat (lines 1-82), then
   OfNat to RLIN.Wk.v (lines 127-159), and saves the entry RLIN.Wk.v, not in projection form, undeclared. *)
Set Lean Error Mode "Skip".
Set Lean Lazy Instantiation.
Redirect "ids_order_saved_wkvl_a.log" Lean Import "../dumps/lean434/ids_wk_b.ndjson" 1 83.
Redirect "ids_order_saved_wkvl.log" Lean Import "../dumps/lean434/ids_wk_b.ndjson" 127 160.
Unset Lean Lazy Instantiation.
Redirect "ids_order_saved_wkvl_map.log" Lean Print Ids.
