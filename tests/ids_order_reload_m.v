From LeanImport Require Import Lean.
From Test Require ids_order_saved_m1.

(* Row X-require-conflict-3 of the Rocq ids (README.md, "Rocq ids", item 9): three libraries that never loaded each
   other key RLIN.Wm's fields three ways: m1 both by name, m2 f by index and g by name, m3 both by index. Loading m2
   records the key conflict of m1 and m2 on RLIN.Wm.f and RLIN.Wm.g; loading m3 records m2 and m3, whose keys differ
   on RLIN.Wm.g only, and the record keeps the names of both conflicts. So the later entry RLIN.Wm.f, whose id m1's
   projection holds, is refused, and Lean Print Ids lists both names. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_reload_m_require2.log" From Test Require ids_order_saved_m2.
Redirect "ids_order_reload_m_require3.log" From Test Require ids_order_saved_m3.
Redirect "ids_order_reload_m.log" Lean Import "../dumps/lean434/ids_wm_b.ndjson".
Redirect "ids_order_reload_m_map.log" Lean Print Ids.
