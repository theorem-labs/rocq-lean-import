From LeanImport Require Import Lean.

(* The literal skip of the walk that puts the held operations' values in place (README, "Transport of proof
   arguments across Nat literals"): dumps/lean434/skip.ndjson, the theorems of dumps/lean434/src/RLI434SK.lean,
   imported under the head's limits. Each is an Int pair whose two sides have different heads (Int.ofNat of a Nat term
   against an OfNat literal), so that literal arithmetic evaluates it and the walk reads its normal forms.
   - Cast: sk_odd (1070), 70000 * 2 + 1, whose value is a literal with a Nat_succ at its top, returned as it is;
     sk_even (1088), 70000 * 2, a literal with a Nat_double at its top, walked down to its first Nat_succ; sk_succ
     (1098) and sk_succ2 (1117), one and two Nat.succ over the held 70000 * 2: a run of Nat_succ that is no literal,
     walked in one loop, its base replaced by the operation's value.
   - No line, the entry declared: sk_lit_only (1130), Nat.succ 140000, a literal with no operation held.
   - The cap at the pairs' needs: sk_odd's first pair needs 4,222 steps (counters of this file), so at the cap 4221
     it is declined and only the second argument casts, at 4222 and 4223 both cast; sk_succ's first pair needs 1,649
     steps, the run walked in one loop, so at the cap 1648 it is declined and only the second argument casts, at 1649
     and 1650 both cast (a walk that compares each Nat_succ of the run with the held operation needs more).
   Each cap row imports its entry under Succeed after the lines before it, so that each sees the same state; each
   Pair Cap line carries #[warnings="-unknown-option"], as in tests/litarith_budget.v. tests/litarith_skip.expect
   checks the logs. Under ci/build-9.2-cut.sh --revert-fix, the fix parent (src/ of afc4ee29) transports two
   arguments of RLI434SK.sk_succ at cap 1648 (litarith_skip_succ_lo.log) where the head transports one, and still
   declares RLI434SK_sk_succ2__nat_eq_1, so the per-fix assertion targets that rejected two-argument line in
   tests/litarith_skip.expect. *)
Set Warnings "+unknown-option".
Set Lean Error Mode "Skip".
Set Lean Entry Timeout 10.
Redirect "litarith_skip_lib.log" Lean Import "../dumps/lean434/skip.ndjson" 1 1070.
#[warnings="-unknown-option"] Set Lean Transport Pair Cap 4221.
Redirect "litarith_skip_odd_lo.log" Succeed Lean Import "../dumps/lean434/skip.ndjson" 1070 1071.
#[warnings="-unknown-option"] Set Lean Transport Pair Cap 4222.
Redirect "litarith_skip_odd_at.log" Succeed Lean Import "../dumps/lean434/skip.ndjson" 1070 1071.
#[warnings="-unknown-option"] Set Lean Transport Pair Cap 4223.
Redirect "litarith_skip_odd_hi.log" Succeed Lean Import "../dumps/lean434/skip.ndjson" 1070 1071.
#[warnings="-unknown-option"] Unset Lean Transport Pair Cap.
Redirect "litarith_skip.log" Lean Import "../dumps/lean434/skip.ndjson" 1070 1098.
#[warnings="-unknown-option"] Set Lean Transport Pair Cap 1648.
(* r5 assertion: "litarith_skip_succ_lo.log" line 1098: RLI434SK.sk_succ: 2 argument(s) transported *)
Redirect "litarith_skip_succ_lo.log" Succeed Lean Import "../dumps/lean434/skip.ndjson" 1098 1099.
#[warnings="-unknown-option"] Set Lean Transport Pair Cap 1649.
Redirect "litarith_skip_succ_at.log" Succeed Lean Import "../dumps/lean434/skip.ndjson" 1098 1099.
#[warnings="-unknown-option"] Set Lean Transport Pair Cap 1650.
Redirect "litarith_skip_succ_hi.log" Succeed Lean Import "../dumps/lean434/skip.ndjson" 1098 1099.
#[warnings="-unknown-option"] Unset Lean Transport Pair Cap.
Redirect "litarith_skip_2.log" Succeed Lean Import "../dumps/lean434/skip.ndjson" 1098.
Redirect "litarith_skip_kept_0.log" Lean Import "../dumps/lean434/skip.ndjson" 1098 1117.
#[warnings="-unknown-option"] Set Lean Transport Pair Cap 1658.
Redirect "litarith_skip_kept.log" Lean Import "../dumps/lean434/skip.ndjson" 1117 1118.
#[warnings="-unknown-option"] Unset Lean Transport Pair Cap.

Check RLI434SK_sk_succ2__nat_eq_1.
