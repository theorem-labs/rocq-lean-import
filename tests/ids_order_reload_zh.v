From LeanImport Require Import Lean.
From Test Require ids_order_saved_z.

(* Row X-require-conflict-none of the Rocq ids (README.md, "Rocq ids", item 9): two libraries that never loaded
   each other fixed the keys of RLIN.Wk differently, and neither keys a field by name: ids_order_saved_z's RLIN.Wk
   has no field, and ids_order_saved_h's keys its one field by index. The later one's hold, the Require warns with
   no name, and the keys line of Lean Print Ids ends with its field of names empty (README.md, "Lean Print Ids"). *)
Set Lean Error Mode "Skip".
Redirect "ids_order_reload_zh_require.log" From Test Require ids_order_saved_h.
Redirect "ids_order_reload_zh_map.log" Lean Print Ids.
