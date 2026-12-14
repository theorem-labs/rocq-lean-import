From LeanImport Require Import Lean.

(* Row X-earlier of the Rocq ids (README.md, "Rocq ids", item 9): RLIN.W.v's export (dumps/lean434/ids_wv.ndjson)
   before RLIN.W's (ids_nowv.ndjson) in one module: the import reads RLIN.W.v, not in projection form, from the
   entries of the earlier export and keys RLIN.W's field by index, the ids of one export. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_earlier_wv.log" Lean Import "../dumps/lean434/ids_wv.ndjson".
Redirect "ids_order_earlier_nowv.log" Lean Import "../dumps/lean434/ids_nowv.ndjson".
Redirect "ids_order_earlier_map.log" Lean Print Ids.
Check RLIN_W_v.
Check RLIN_W__m0.
