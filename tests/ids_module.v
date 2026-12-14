From LeanImport Require Import Lean.

(* Row X-module of the Rocq ids (README.md, "Rocq ids", item 9): after End M the importer's state is M's, merged from
   its kept leaves, with no conflict: RLIN.W.v of a later import is refused, its id kept for M's projection. *)
Set Lean Error Mode "Skip".
Module M.
Redirect "ids_module_m.log" Lean Import "../dumps/lean434/ids_nowv.ndjson".
End M.
Redirect "ids_module.log" Lean Import "../dumps/lean434/ids_wv.ndjson".
Redirect "ids_module_map.log" Lean Print Ids.
