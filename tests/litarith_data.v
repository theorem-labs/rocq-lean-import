From LeanImport Require Import Lean.

(* A held decision's cast only inside a proposition (README, "Transport of proof arguments across Nat literals": a
   held decision only in an entry whose declared type is a proposition; a proof argument of data is not cast):
   dumps/lean434/data.ndjson, the definitions and theorems of dumps/lean434/src/RLI434Data.lean, imported whole under
   the head's limits. Each row's proof argument is @id (min 70000 80000 = 70000) rfl where 70000 = 70000 is
   expected, a pair that needs a held decision.
   - No line, the entry declared: data_ok (1921), a Subtype, and data_opt (1964), an Option of one: definitions of
     data, so no held decision and no cast.
   - Cast: data_ok._proof_1 (1909), the theorem Lean extracts from data_ok's proof field, a proposition; prop_ok
     (1966) and prop_pair (2010), the same pair in a proposition (prop_ok reuses the lemma of data_ok._proof_1, the
     same two terms); two_args (2063), two such proof arguments in one proposition.
   The row whose lemma id is taken is tests/litarith_data_taken.v (an export is imported once per file).
   tests/litarith_data.expect checks the log. *)
(* r5 log lacks: "litarith_data.log" line 1909: RLI434D.data_ok._proof_1: 1 argument(s) transported (RLI434D_data_ok__proof_1__s7s7ls8ll__nat_eq_5) *)
Set Warnings "+unknown-option".
Set Lean Error Mode "Skip".
Set Lean Entry Timeout 10.
Redirect "litarith_data.log" Lean Import "../dumps/lean434/data.ndjson".

(* r5 error: The reference RLI434D_data_ok__proof_1__s7s7ls8ll__nat_eq_5 was not found *)
Check RLI434D_data_ok__proof_1__s7s7ls8ll__nat_eq_5.
