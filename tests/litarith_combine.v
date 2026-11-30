From LeanImport Require Import Lean.

(* Held decisions (README, "Transport of proof arguments across Nat literals"): Lean's omega's Constraint.combine
   takes the larger lower bound and the smaller upper bound by Int.instMax and Int.instMin, whose if a ≤ b is a match
   on Decidable over a chain that waits on a held Int subtraction when an operand is 65536 or more: the match is a
   held decision, the one match with parameters that a chain may wait through, and the pair casts once the decision
   has its value with its nested proofs placed as lemma constants. dumps/lean434/combine.ndjson, the theorems of
   dumps/lean434/src/RLI434Combine.lean (lines 2232 to 2559), each lhs = rhs proved by @id _ rfl:
   - Cast: comb_min_false (2232), comb_min_true (2242), comb_max_true (2258) and comb_both (2267), combine on bounds
     of 70000 to 110000; min_65536 (2469) and min_65537 (2482), min at and above the held operation's bound.
   - No line, the entry declared: comb_held_p (2439), whose decision's proposition holds a term the round would hold
     (Int.ofNat (70000 * 2)): no held decision, the match is the third class; min_65535 (2456): nothing held below
     the bound; opt_guard (2559), an Option match over a chain through a held decision: the guard of a match whose
     type has parameters stays for every other type.
   - The pair's cap and the part's budget at comb_min_false's need, after the lines before it (1 to 2231), each
     import under Succeed so that each sees the same state: its pair needs 48,869 steps (counters of this file), so
     at the cap 48868 the pair is declined and no line is written, at 48869 and 48870 it casts; its argument's part
     is 56,995 steps, so at the budget 56994 the pass stops, at 56995 and 56996 it casts. Each Pair Cap line carries
     #[warnings="-unknown-option"], as in tests/litarith_budget.v.
   The row whose lemma id is taken is tests/litarith_combine_taken.v (an export is imported once per file).
   tests/litarith_combine.expect checks the logs. *)
(* r5 log lacks: "litarith_combine.log" line 2232: RLI434CB.comb_min_false: 1 argument(s) transported (RLI434CB_comb_min_false__nat_eq_4) *)
Set Warnings "+unknown-option".
Set Lean Error Mode "Skip".
Set Lean Entry Timeout 10.
Redirect "litarith_combine_lib.log" Lean Import "../dumps/lean434/combine.ndjson" 1 2232.
#[warnings="-unknown-option"] Set Lean Transport Pair Cap 48868.
Redirect "litarith_combine_cap_lo.log" Succeed Lean Import "../dumps/lean434/combine.ndjson" 2232 2233.
#[warnings="-unknown-option"] Set Lean Transport Pair Cap 48869.
Redirect "litarith_combine_cap_at.log" Succeed Lean Import "../dumps/lean434/combine.ndjson" 2232 2233.
#[warnings="-unknown-option"] Set Lean Transport Pair Cap 48870.
Redirect "litarith_combine_cap_hi.log" Succeed Lean Import "../dumps/lean434/combine.ndjson" 2232 2233.
#[warnings="-unknown-option"] Unset Lean Transport Pair Cap.
Set Lean Transport Step Budget 56994.
Redirect "litarith_combine_part_stop.log" Succeed Lean Import "../dumps/lean434/combine.ndjson" 2232 2233.
Set Lean Transport Step Budget 56995.
Redirect "litarith_combine_part.log" Succeed Lean Import "../dumps/lean434/combine.ndjson" 2232 2233.
Set Lean Transport Step Budget 56996.
Redirect "litarith_combine_part_over.log" Succeed Lean Import "../dumps/lean434/combine.ndjson" 2232 2233.
Unset Lean Transport Step Budget.
Redirect "litarith_combine.log" Lean Import "../dumps/lean434/combine.ndjson" 2232.
