From LeanImport Require Import Lean.
From Test Require ids_order_saved_g.

(* Row X-require-conflict of the Rocq ids (README.md, "Rocq ids", item 9): two libraries that never loaded each
   other fixed the keys of RLIN.Wk differently; the later one's hold, the Require warns, and RLIN.Wk at a new
   instance is refused, the message naming both libraries. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_reload_gh_require.log" From Test Require ids_order_saved_h.
Redirect "ids_order_reload_gh.log" Lean Import "../dumps/lean434/ids_wk_b.ndjson".
Redirect "ids_order_reload_gh_map.log" Lean Print Ids.
