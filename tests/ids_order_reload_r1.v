From LeanImport Require Import Lean.
From Test Require ids_order_saved_r1.

(* Row X-lazy-declared of the Rocq ids (README.md, "Rocq ids", item 9), its loader: it loads ids_order_saved_r1 (and
   so ids_order_saved_g) and records no key conflict, since that module saved no RLIN.Wk.v; it holds the module's
   RLIN.Wk at instance 1, and its own import of ids_wk_b.ndjson, without lazy mode, refuses RLIN.Wk.v (RLIN.Wk has
   that projection at instance 0): the same outcome as the module's. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_reload_r1.log" Lean Import "../dumps/lean434/ids_wk_b.ndjson".
Redirect "ids_order_reload_r1_map.log" Lean Print Ids.
