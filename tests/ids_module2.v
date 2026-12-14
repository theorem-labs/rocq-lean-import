From LeanImport Require Import Lean.

(* Row X-module-2 of the Rocq ids (README.md, "Rocq ids", item 9): a module's first import writes a whole leaf. At
   End M the Require of ids_order_saved_a replays before M's leaf, and that whole leaf puts this file's RLINP back,
   as whole-state leaves would. *)
Set Lean Error Mode "Skip".
Redirect "ids_module2_nowv.log" Lean Import "../dumps/lean434/ids_nowv.ndjson".
Module M.
Redirect "ids_module2_wu.log" Lean Import "../dumps/lean434/ids_wu_a.ndjson".
From Test Require ids_order_saved_a.
End M.
Redirect "ids_module2_map.log" Lean Print Ids.
