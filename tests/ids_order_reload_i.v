From LeanImport Require Import Lean.
From Test Require ids_order_saved_i.

(* Row X-require-later-inst of the Rocq ids (README.md, "Rocq ids", item 8): RLIN.Ws at instance 1, a record there,
   asked for after the loaded library's entry RLIN.Ws.x at instance 1 holds its projection's id: RLIN.Ws is refused
   at 1, and with it RLIN.useWs. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_reload_i.log" Lean Import "../dumps/lean434/ids_ws_b.ndjson".
Redirect "ids_order_reload_i_map.log" Lean Print Ids.
