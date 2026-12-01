From LeanImport Require Import Lean.

(* The step budget of each part of an entry (README, "Lean Transport Step Budget"): N steps for the entry's own
   scans and walks, and N for each argument the pass looks at; over a part's N the pass stops and the entry's own
   value goes to the kernel. dumps/lean434/fin_parts.ndjson is dumps/lean434/utf8size_one.ndjson with one theorem
   added after it, RLI434Fin.many127_1 : forall v : UInt32, v <= UInt32.ofNatLT 127 _ -> v <= (127 : UInt32)
   := fun v h => h (export line 11275).
  - Char.utf8Size_eq_one_iff (export line 11238): its own part needs 16,609 steps, its largest of 60 arguments
    34,292, and all its parts together 335,764 (with each cast's places paid, gbv-table.md). At N = 34,293 and
    34,292 the pass completes; at 34,291 it stops at that argument, in both rows below that set it (the first was the
    total's row before open places), and the kernel's own conversion then takes far longer than the 10 s limit
    below (about 1,100 s on the Rocq 9.2 cut). The largest argument needs more than a tenth of the total, so no N
    lets the total stop this entry first; tests/bvfin_budget.v and tests/litarith_budget.v test the total. Before
    open places the own part needed 25,784 steps, the largest argument 29,631 and the total 330,372 (more than 10 N
    for N below 33,038: at N = 33,037 the total stopped the pass, at 29,630 that argument); open places (README,
    "Lean Transport Step Budget") moved the test of the entry's type, which its first reader pays, out of the own
    part into an argument's, and added their guard and search at each place where the two types differ in shape:
    9,175 steps fewer in the own part, 14,567 more in the arguments. The log names of the rows of both entries keep
    the budgets they had before. The held decisions of literal arithmetic, whose setup reads Lean's Decidable and
    False, had added 7 steps to the own part (25,776, a total of 330,364 and N = 33,037 before them), and 8 to
    many127_1's.
  - RLI434Fin.many127_1: its own part needs 756 steps, and its largest argument 13,339 (13,324 before open places,
    their guard). At N = 13,340 and 13,339 the pass completes; at 13,338 it stops at that argument, and the kernel
    times out as above.
   - The total for all the parts of an entry is 10 N, or the largest integer when 10 N is larger (max_int, 2 ^ 62 - 1
     on 64 bits): at N = max_int / 10 - 1, max_int / 10 and max_int / 10 + 1 (461168601842738789, ...790, ...791),
     where 10 N first exceeds max_int, and at N = max_int itself (4611686018427387903), many127_1 is transported.
   - N = 1, the smallest budget, is accepted, and the pass stops at its second step.
   Each row but the last of each entry runs under Succeed, which undoes the import, so that the next row imports
   the same entry again. An importer without the option fails at the Set below.
   tests/nat_transport_parts.expect checks the logs. *)
Set Warnings "+unknown-option".
Set Lean Transport Step Budget 1000000.
Set Lean Error Mode "Skip".
Set Lean Entry Timeout 10.
Redirect "nat_transport_parts_base.log" Lean Import "../dumps/lean434/fin_parts.ndjson" 1 11238.

Set Lean Transport Step Budget 34293.
Redirect "nat_transport_parts_entry_33039.log" Succeed Lean Import "../dumps/lean434/fin_parts.ndjson" 11238 11239.
Set Lean Transport Step Budget 34292.
Redirect "nat_transport_parts_entry_33038.log" Succeed Lean Import "../dumps/lean434/fin_parts.ndjson" 11238 11239.
Set Lean Transport Step Budget 34291.
Redirect "nat_transport_parts_entry_33037.log" Succeed Lean Import "../dumps/lean434/fin_parts.ndjson" 11238 11239.
Set Lean Transport Step Budget 34291.
Redirect "nat_transport_parts_entry_29630.log" Lean Import "../dumps/lean434/fin_parts.ndjson" 11238 11239.
Fail Check Char_utf8Size_eq_one_iff.

Set Lean Transport Step Budget 13340.
Redirect "nat_transport_parts_arg_13325.log" Succeed Lean Import "../dumps/lean434/fin_parts.ndjson" 11239.
Set Lean Transport Step Budget 13339.
Redirect "nat_transport_parts_arg_13324.log" Succeed Lean Import "../dumps/lean434/fin_parts.ndjson" 11239.
Set Lean Transport Step Budget 461168601842738789.
Redirect "nat_transport_parts_max_m1.log" Succeed Lean Import "../dumps/lean434/fin_parts.ndjson" 11239.
Set Lean Transport Step Budget 461168601842738790.
Redirect "nat_transport_parts_max.log" Succeed Lean Import "../dumps/lean434/fin_parts.ndjson" 11239.
Set Lean Transport Step Budget 461168601842738791.
Redirect "nat_transport_parts_max_p1.log" Succeed Lean Import "../dumps/lean434/fin_parts.ndjson" 11239.
Set Lean Transport Step Budget 4611686018427387903.
Redirect "nat_transport_parts_max_int.log" Succeed Lean Import "../dumps/lean434/fin_parts.ndjson" 11239.
Set Lean Transport Step Budget 1.
Redirect "nat_transport_parts_one.log" Succeed Lean Import "../dumps/lean434/fin_parts.ndjson" 11239.
Set Lean Transport Step Budget 13338.
Redirect "nat_transport_parts_arg_13323.log" Lean Import "../dumps/lean434/fin_parts.ndjson" 11239.
Fail Check RLI434Fin_many127_1.
