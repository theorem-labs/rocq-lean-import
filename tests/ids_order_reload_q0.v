From LeanImport Require Import Lean.
From Test Require ids_order_saved_q0.

(* Row X-lazy-require-0 of the Rocq ids (README.md, "Rocq ids", item 9), through a loader of the library that saved
   RLIN.Wk under Lean Lazy Instantiation before the Require that recorded the conflict (ids_order_saved_q0): it reads
   the same record. An export that asks for RLIN.Wk at instance 1 (ids_wk_u.ndjson) is refused, and one that asks
   for it at instance 0 (ids_wk_u0.ndjson) is accepted, RLIN.Wk at instance 0 being declared here from the library's
   exempt entry; tests/ids_order_reload_q1.v meets the same with the library saved without lazy mode. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_reload_q0_u.log" Lean Import "../dumps/lean434/ids_wk_u.ndjson".
Redirect "ids_order_reload_q0.log" Lean Import "../dumps/lean434/ids_wk_u0.ndjson".
Redirect "ids_order_reload_q0_map.log" Lean Print Ids.
