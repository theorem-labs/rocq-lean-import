From LeanImport Require Import Lean.

(* A library of row X-lazy-require of the Rocq ids (README.md, "Rocq ids", item 9): it imports two ranges of
   dumps/lean434/ids_wk_b.ndjson that leave out RLIN.Wk (line 83), Nat (lines 1-82), then OfNat to RLIN.Wk.v
   (lines 127-159): an entry RLIN.Wk.v, not in projection form, and no RLIN.Wk. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_saved_wkv_a.log" Lean Import "../dumps/lean434/ids_wk_b.ndjson" 1 83.
Redirect "ids_order_saved_wkv.log" Lean Import "../dumps/lean434/ids_wk_b.ndjson" 127 160.
Redirect "ids_order_saved_wkv_map.log" Lean Print Ids.
