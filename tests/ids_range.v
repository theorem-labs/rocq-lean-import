From LeanImport Require Import Lean.

(* Row P-range of the Rocq ids (README.md, "Rocq ids", item 9): dumps/lean434/ids.ndjson in two ranges split between
   RLIN.W2 (line 455) and RLIN.W2.v (line 458). The pass reads the whole file before the first range, so RLIN.W2's
   field is keyed by index there, and RLIN.W2.v is a definition of its own in the second range. *)
Set Lean Error Mode "Skip".
Redirect "ids_range_1.log" Lean Import "../dumps/lean434/ids.ndjson" 1 458.
Redirect "ids_range_2.log" Lean Import "../dumps/lean434/ids.ndjson" 458.
Redirect "ids_range_map.log" Lean Print Ids.
Check RLIN_W2__m0.
Check RLIN_W2_v.
