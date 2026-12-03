From LeanImport Require Import Lean.
From Test Require ids_order_saved_a.

(* Row X-require-earlier of the Rocq ids (README.md, "Rocq ids", item 9): X-earlier across Require. The loaded
   library's entries hold RLIN.W.v, so RLIN.W's field is keyed by index. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_reload_a.log" Lean Import "../dumps/lean434/ids_nowv.ndjson".
Redirect "ids_order_reload_a_map.log" Lean Print Ids.
Check RLIN_W__m0.
