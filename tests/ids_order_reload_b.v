From LeanImport Require Import Lean.
From Test Require ids_order_saved_b.

(* Row X-require-later of the Rocq ids (README.md, "Rocq ids", items 8 and 9): X-later across Require. RLIN.W.v is
   refused, its id kept for the projection the loaded library declared; no id names two constants. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_reload_b.log" Lean Import "../dumps/lean434/ids_wv.ndjson".
Redirect "ids_order_reload_b_map.log" Lean Print Ids.
