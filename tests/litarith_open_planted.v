From LeanImport Require Import Lean.

(* An open place's sub-term whose value the kernel refuses (README, "Transport of proof arguments across Nat literals"):
   dumps/lean434/litarith_open_planted.ndjson is litarith_open.ndjson with the library's Nat.mod renamed Nat.modLib
   and the fixtures' RLI434O.pmod named Nat.mod, its value RLI434O.zero2's (fun _ _ => 0), as
   litarith_planted.ndjson (its row in dumps/lean434/README.md). o_refused's argument side holds 300 * 1000, then
   Nat.mod 70000 69999: the pass reads Nat.mod by its name and evaluates 1, a held remainder whose certificate the
   kernel refuses (this Nat.mod is 0). The refusal is logged and the whole argument keeps Lean's term: the other
   sub-term (300 * 1000, evaluated before it) gets no cast either; the kernel accepts Lean's term, which never
   computes either sub-term. The other rows cast as in tests/litarith_open.v: o_big too, with the planted Nat.mod,
   and it is not skipped. The refused rows o_refused2 (the refusal on the expected side, after a sub-term of the
   argument's side was valued) and l_refused (a let's value) keep Lean's term the same way. o_rel_a is imported
   alone at 20 s and o_rel_b times out at 10 s, as in tests/litarith_open.v. tests/litarith_open_planted.expect
   checks the logs. *)
Set Warnings "+unknown-option".
Set Lean Error Mode "Skip".
Set Lean Entry Timeout 10.
(* Before open places this test compiles; o_big (the corpus shape) is then skipped at the time limit, which
   tests/litarith_open_planted.expect refuses after the compile (ci/build-9.2-cut.sh --revert-fix): *)
(* r5 assertion: "litarith_open_planted.log" Skipping: Error at line 20843 (for RLI434O.o_big) *)
Redirect "litarith_open_planted.log" Lean Import "../dumps/lean434/litarith_open_planted.ndjson" 1 22666.
Set Lean Entry Timeout 20.
Redirect "litarith_open_planted_rel_a.log" Lean Import "../dumps/lean434/litarith_open_planted.ndjson" 22666 22667.
Set Lean Entry Timeout 10.
Redirect "litarith_open_planted_2.log" Lean Import "../dumps/lean434/litarith_open_planted.ndjson" 22667.
Check RLI434O_o_refused.
Check RLI434O_o_refused2.
