From LeanImport Require Import Lean.

(* Row X-later of the Rocq ids (README.md, "Rocq ids", items 8 and 9): RLIN.W's export (ids_nowv.ndjson) before
   RLIN.W.v's (ids_wv.ndjson): RLIN.W's field is keyed by name, and the later RLIN.W.v, not in projection form, is
   refused, the message naming the projection that holds the id. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_later_nowv.log" Lean Import "../dumps/lean434/ids_nowv.ndjson".
Redirect "ids_order_later_wv.log" Lean Import "../dumps/lean434/ids_wv.ndjson".
Redirect "ids_order_later_map.log" Lean Print Ids.
