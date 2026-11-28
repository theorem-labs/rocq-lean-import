From LeanImport Require Import Lean.

(* A library of row X-require-later-inst of the Rocq ids (README.md, "Rocq ids", items 8 and 9): RLIN.Ws
   (dumps/lean434/ids_ws_s.ndjson), its field keyed by name and no record at instance 0, then RLIN.Ws.x at instances
   0 and 1 (ids_ws_x.ndjson), entries of their own: S has no projection at instance 0 and is not declared at 1. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_saved_i_s.log" Lean Import "../dumps/lean434/ids_ws_s.ndjson".
Redirect "ids_order_saved_i_x.log" Lean Import "../dumps/lean434/ids_ws_x.ndjson".
Redirect "ids_order_saved_i_map.log" Lean Print Ids.
Check RLIN_Ws_x.
Check RLIN_Ws_x__i1.
