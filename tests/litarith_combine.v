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
     import under Succeed so that each sees the same state: its pair needs 42,391 steps (counters of this file; the
     literals of its normal forms are not walked, and its decision's own lemma is placed as a constant), so at the
     cap 42390 the pair is declined and no line is written, at 42391 and 42392 it casts; its argument's part is
     50,544 steps, so at the budget 50543 the pass stops, at 50544 and 50545 it casts. Each Pair Cap line carries
     #[warnings="-unknown-option"], as in tests/litarith_budget.v. Before open places the pair needed 42,422 steps
     and the part 50,554: the test of the entry's type, which the held decision's pair paid (31 steps), is paid
     before the pair since, at the first place the walk keeps whole (README, "Lean Transport Step Budget"), 10 of its
     steps in the entry's own part; the entry's total is the same.
   The row whose lemma id is taken is tests/litarith_combine_taken.v (an export is imported once per file).
   tests/litarith_combine.expect checks the logs. *)
(* r5 log lacks: "litarith_combine.log" line 2232: RLI434CB.comb_min_false: 1 argument(s) transported (RLI434CB_comb_min_false__nat_eq_5) *)
Set Warnings "+unknown-option".
Set Lean Error Mode "Skip".
Set Lean Entry Timeout 10.
Redirect "litarith_combine_lib.log" Lean Import "../dumps/lean434/combine.ndjson" 1 2232.
#[warnings="-unknown-option"] Set Lean Transport Pair Cap 42390.
Redirect "litarith_combine_cap_lo.log" Succeed Lean Import "../dumps/lean434/combine.ndjson" 2232 2233.
#[warnings="-unknown-option"] Set Lean Transport Pair Cap 42391.
Redirect "litarith_combine_cap_at.log" Succeed Lean Import "../dumps/lean434/combine.ndjson" 2232 2233.
#[warnings="-unknown-option"] Set Lean Transport Pair Cap 42392.
Redirect "litarith_combine_cap_hi.log" Succeed Lean Import "../dumps/lean434/combine.ndjson" 2232 2233.
#[warnings="-unknown-option"] Unset Lean Transport Pair Cap.
Set Lean Transport Step Budget 50543.
Redirect "litarith_combine_part_stop.log" Succeed Lean Import "../dumps/lean434/combine.ndjson" 2232 2233.
Set Lean Transport Step Budget 50544.
Redirect "litarith_combine_part.log" Succeed Lean Import "../dumps/lean434/combine.ndjson" 2232 2233.
Set Lean Transport Step Budget 50545.
Redirect "litarith_combine_part_over.log" Succeed Lean Import "../dumps/lean434/combine.ndjson" 2232 2233.
Unset Lean Transport Step Budget.
Redirect "litarith_combine.log" Lean Import "../dumps/lean434/combine.ndjson" 2232.

(* r5 error: The reference RLI434CB_comb_min_false__nat_eq_5 was not found *)
Check RLI434CB_comb_min_false__nat_eq_5.
