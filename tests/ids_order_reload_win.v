From LeanImport Require Import Lean.

(* Row X-lazy-inst of the Rocq ids (README.md, "Rocq ids", item 9), without lazy mode, the twin of
   tests/ids_order_reload_wi.v: ids_order_saved_win declared RLIN.Wk at instance 1 when it saved RLIN.useWk, before
   any conflict, so after ids_order_saved_wkv the export that asks for RLIN.Wk at instance 1
   (dumps/lean434/ids_wk_u2.ndjson, line 185, RLIN.useWk2) is accepted with that constant. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_reload_win_require_i.log" From Test Require ids_order_saved_win.
Redirect "ids_order_reload_win_require_v.log" From Test Require ids_order_saved_wkv.
Redirect "ids_order_reload_win.log" Lean Import "../dumps/lean434/ids_wk_u2.ndjson" 185.
Redirect "ids_order_reload_win_map.log" Lean Print Ids.
