From LeanImport Require Import Lean.

(* The step budget of the transport pass for an entry as a whole (README, "Lean Transport Step Budget"): each part
   of an entry (its own scans and walks, and each argument the pass looks at) has N steps, and all its parts
   together 10 N. dumps/lean434/nat_budget_total.ndjson is dumps/lean434/nat_budget.ndjson up to RLI434D1.refl with,
   for each of three rows R, a function RLI434D1.take_R of a Nat and 14 proofs of c11 = y_j (c11 is 8 ^ 4 = 4096,
   each y_j a sum of two literals that no other place of the file has) and an entry
     RLI434D1.R : Nat := RLI434D1.take_R t (Eq.refl c11) ... (Eq.refl c11)
  (export lines 1145, 1266 and 1389). The pass gives each argument a lemma c11 = y_j, at 489,000 to 492,000 steps an
  argument (every term a proof places is paid, gcurl-table-g-p.md, and every term a cast places, gbv-table.md), and
  each entry's own part takes about 58,400 steps. N below (691,462) is the least N at which at fits. Each part
  stays below N, so these boundaries test the total: at N - 1 the pass stops for at, at N and N + 1 it casts.
  The pass transports the arguments of under and stops at over, whose own value the kernel then accepts.
  The functions take_R are
  one part each, their own walk, of 58,441 to 58,780 steps (each walks its fourteen literals near 4096, each a
  chain of Nat_succ, once): the lines before under are imported at take_under's part - 1
  (58,440), so that the pass stops at take_under, and its value, which has nothing to transport, is Lean's as
  before. An importer without the option fails at the first Set below. tests/nat_transport_total.expect checks
  the logs.
   With the rule of dependent places (README, "Transport of proof arguments across Nat literals": each cast first
   reads the places of its holes) the budgets of this file moved, each measured with step counters in this file's
   order: nat_transport_total 691,462 from 691,422. *)
Set Warnings "+unknown-option".
Set Lean Transport Step Budget 58440.
Set Lean Error Mode "Skip".
Set Lean Entry Timeout 60.
Redirect "nat_transport_total_take.log" Lean Import "../dumps/lean434/nat_budget_total.ndjson" 1 1145.
Set Lean Transport Step Budget 691461.
Redirect "nat_transport_total_lo.log" Succeed Lean Import "../dumps/lean434/nat_budget_total.ndjson" 1145.
Set Lean Transport Step Budget 691463.
Redirect "nat_transport_total_hi.log" Succeed Lean Import "../dumps/lean434/nat_budget_total.ndjson" 1145.
Set Lean Transport Step Budget 691462.
Redirect "nat_transport_total.log" Lean Import "../dumps/lean434/nat_budget_total.ndjson" 1145.

Check RLI434D1_under__nat_eq_14.
Check RLI434D1_at__nat_eq_14.
Check RLI434D1_over.
(* The lemmas the pass declared for over before it stopped stay declared (README, "Transport of proof arguments
   across Nat literals"); over's value is Lean's. *)
Check RLI434D1_over__nat_eq_1.
