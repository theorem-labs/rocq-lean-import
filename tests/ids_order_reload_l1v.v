From LeanImport Require Import Lean.
From Test Require ids_order_saved_wkv.

(* Row X-lazy-require of the Rocq ids (README.md, "Rocq ids", item 9), its second order: a library holding an entry
   RLIN.Wk.v, not in projection form (ids_order_saved_wkv), then one that never loaded it and saved RLIN.Wk
   undeclared under Lean Lazy Instantiation, its field keyed by name (ids_order_saved_l1). As without lazy mode,
   the second Require warns, and the export that then asks for RLIN.Wk at instance 1 (ids_wk_u.ndjson,
   RLIN.useWk) is refused. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_reload_l1v_require.log" From Test Require ids_order_saved_l1.
Redirect "ids_order_reload_l1v.log" Lean Import "../dumps/lean434/ids_wk_u.ndjson".
Redirect "ids_order_reload_l1v_map.log" Lean Print Ids.
