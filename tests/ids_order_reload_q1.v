From LeanImport Require Import Lean.
From Test Require ids_order_saved_q1.

(* Row X-lazy-require-0 of the Rocq ids (README.md, "Rocq ids", item 9), through a loader of the library that saved
   RLIN.Wk without lazy mode before the Require that recorded the conflict (ids_order_saved_q1): an export that asks
   for RLIN.Wk at instance 1 (ids_wk_u.ndjson) is refused, and one that asks for it at instance 0 (ids_wk_u0.ndjson)
   is accepted with the library's constant, as tests/ids_order_reload_q0.v meets with the library saved under lazy
   mode. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_reload_q1_u.log" Lean Import "../dumps/lean434/ids_wk_u.ndjson".
Redirect "ids_order_reload_q1.log" Lean Import "../dumps/lean434/ids_wk_u0.ndjson".
Redirect "ids_order_reload_q1_map.log" Lean Print Ids.
