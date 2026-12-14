From LeanImport Require Import Lean.

(* With no export recursor of T, recursor agreement cannot hide a wrong squash decision before the match. *)
Set Lean Error Mode "Fail".
Redirect "squashify_match_norec_import.log" Lean Import "../dumps/lean434/squash_norec_t.ndjson".

Redirect "squashify_match_norec_T.log" Fail Definition RLI434Sq_pick_norec (t : RLI434Sq_T) :
  RLI434Sq_K RLI434Sq_T :=
  match t with RLI434Sq_T_mk b => b end.

Redirect "squashify_match_norec_pa.log" Print Assumptions RLI434Sq_T.
Redirect "squashify_match_norec_ctor_pa.log" Print Assumptions RLI434Sq_T_mk.
Check RLI434Sq_T_sind.
Fail Check RLI434Sq_T_rect.
Fail Check RLI434Sq_T_ind.
Fail Check RLI434Sq_T_rec.
