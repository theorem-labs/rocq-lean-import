From LeanImport Require Import Lean.

(* A library of row X-require-conflict-none of the Rocq ids (README.md, "Rocq ids", item 9): it imports
   dumps/lean434/ids_wk_z.ndjson, an RLIN.Wk with no field, so the keys of its fields are none at all and
   RLIN.Wk has no projection. tests/ids_order_reload_zh.v loads it. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_saved_z.log" Lean Import "../dumps/lean434/ids_wk_z.ndjson".
Redirect "ids_order_saved_z_map.log" Lean Print Ids.
