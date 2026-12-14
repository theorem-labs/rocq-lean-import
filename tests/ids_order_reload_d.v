From LeanImport Require Import Lean.
From Test Require ids_order_saved_b.

(* Rows X-require-two and D-require-two of the Rocq ids (README.md, "Rocq ids", item 9): two libraries that never
   loaded each other, loaded one after the other, merge: the first one's keys, entries and constants survive the
   second's load. Both declared the schemes of the predeclared Nat, whose constants the second load replaces with a
   warning. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_reload_d_require.log" From Test Require ids_order_saved_c.
Redirect "ids_order_reload_d.log" Lean Import "../dumps/lean434/ids_wv.ndjson".
Redirect "ids_order_reload_d_map.log" Lean Print Ids.
