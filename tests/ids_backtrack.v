From LeanImport Require Import Lean.

(* Row X-backtrack of the Rocq ids (README.md, "Rocq ids", item 9): the field keys of a structure whose import is
   undone (a) or refused (b) are not kept: (a) Succeed undoes the import of RLIN.Wk with its field keyed by name, and
   the next export's own pass keys it by index; (b) RLIN.Wq's constructor id is taken, so RLIN.Wq is refused after
   its keys were written, and the next export keys RLIN.Wq's field by index. *)
Set Lean Error Mode "Skip".
Succeed Lean Import "../dumps/lean434/ids_wk_a.ndjson".
Redirect "ids_backtrack_a.log" Lean Import "../dumps/lean434/ids_wk_b.ndjson".
Check RLIN_Wk_v.
Check RLIN_useWk.
Definition RLIN_Wq_mk := 0.
Redirect "ids_backtrack_qa.log" Lean Import "../dumps/lean434/ids_wq_a.ndjson".
Redirect "ids_backtrack_qb.log" Lean Import "../dumps/lean434/ids_wq_b.ndjson".
Check RLIN_Wq_v.
Check RLIN_Wq__m0.
Redirect "ids_backtrack_map.log" Lean Print Ids.
