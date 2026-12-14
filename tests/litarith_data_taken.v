From LeanImport Require Import Lean.

(* A taken lemma id in an entry with two held-decision arguments (README, "Rocq ids", item 8):
   dumps/lean434/data.ndjson imported whole, as in tests/litarith_data.v, after RLI434D_two_args__nat_eq_3, the id of
   the lemma constant of two_args's first argument, is declared: that lemma is refused, its message names the id,
   and the first argument keeps Lean's term; the second argument still casts (3 arguments transported, 4 with the
   id free). tests/litarith_data_taken.expect checks the log. *)
(* r5 log lacks: "litarith_data_taken.log" line 2063: RLI434D.two_args: the generated lemma RLI434D_two_args__nat_eq_3 is refused: its Rocq id is already declared in this module *)
Set Warnings "+unknown-option".
Set Lean Error Mode "Skip".
Set Lean Entry Timeout 10.
Definition RLI434D_two_args__nat_eq_3 := 0.
Redirect "litarith_data_taken.log" Lean Import "../dumps/lean434/data.ndjson".

(* r5 error: The reference RLI434D_two_args__nat_eq_6 was not found *)
Check RLI434D_two_args__nat_eq_6.
