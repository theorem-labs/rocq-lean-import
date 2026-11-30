From LeanImport Require Import Lean.

(* Literal arithmetic, the evaluator's rule (README, "Transport of proof arguments across Nat literals"): a place
   of two closed terms of a data type with different heads, which the pass evaluates in rounds, holding each Nat
   operation of 65536 or more, and proves equal by a lemma a = d at their type. dumps/lean434/litarith.ndjson is
   exported from dumps/lean434/src/RLI434LitArith.lean; its lines 1 to 23878 are the definitions every
   litarith test imports first, and this test's theorems are lines 23890 to 24190. Each theorem passes a proof
   of Q 65536 a where Q 65536 d is expected; most pairs are mk_x against mk_x' at a type _ × Nat whose second
   fields are 65536 - 31 against 65505, a held subtraction whose sub-lemma gives the pair a proof to make.
   Cast at the default cap, though not at the cap of 200000 that the charges of every placed term were first
   measured at (gcurl-table-g-p.md, its loss list):
   - tidy_big (23923): omega's tidyConstraint on Int literals near 2 ^ 32 and a coefficient of 4096, the assemble
     roots' own form (the roots' lemma _5; the importer writes 4096 unary, below 5000): the pair needs 207,276 steps
     in this file's order, more than 200000 and less than the default cap, so it casts; with the src/ of the fix's
     parent the kernel checks Lean's term and does not end within the 10 s limit, so the entry is skipped there.
   Cast:
   - c_match (23933), c_fix (23941), c_proj (23949): a match, a fixpoint and a projection on a constructor;
     c_match_f (26076, after the lines of every other test): cond false 0 1, the branch of Bool's first
     constructor;
   - w_fix (23968): Int.subNatNat 65536 32 against Int.ofNat 65504, a fixpoint waiting on the held 32 - 65536 for
     one round (the roots' case); w_fix_dep (23978): a dependent eliminator of a structure Pk waiting on
     65536 - 1, whose return predicate, branches and dependent field hold the held 65536 + 1;
   - w_match (23996): a match waiting on a held decide (256 ∣ 256 * 65536), proved in the next round;
   - s_head (24046): an axiom's application, its own weak head normal form; s_param (24056): a stuck eliminator
     in a lambda's body, a position the evaluation does not evaluate;
   - values_differ_l (24113): two sides of different values (some 0 against some 1) under ign, beside the Nat
     place 4999 + 1 against 5000: no lemma for the first pair, the Nat place cast;
   - same_heads (24121): some (65536 - 31) against some 65505, the same heads: the lemma at Nat of the place
     inside; open_pair_l (24132): x + (65536 - 31) against x + 65505 under a forall: the closed place inside;
   - rounds_15 (24160) and rounds_16 (24173): 15 and 16 replacement rounds, both places cast (rounds_15's first
     place's pair needs 217,652 steps in this file's order, more than 200000, under which it had the replacement
     field's lemma alone: gcurl-table-g-p.md, its loss list); rounds_17 (24190): 17 replacement rounds, the
     replacement field's lemma alone. The three are imported on their own at an Entry
     Timeout of 60 s: with no lemma for the first place, the kernel computes 17 x - 65536 steps on the unary
     Nat (12.4 s on the narrowed prototype).
   No line, the entry declared (the kernel converts the pair as without the pass):
   - w_unresolved (24004) and e_memo (24014): a wait no round resolves (257 does not divide 256 * 65536), the
     second time a memo hit of the same round; s_match (24022), s_fix (24030), s_proj (24038): a match, a
     fixpoint and a projection on an axiom (the third class); field_unvalued (24064): axN + 3, an operand with
     no value; nothing_held (24074): on1 3 against on2 3, nothing held; unknown_param (24086): parameters Fin
     (1 + 1) and Fin 2, normal forms of no known order; type_fun (24142): two functions, a type whose sort the
     bounded query does not read; type_fun_held (25997, after the lines of every other test): tfa against tfd at
     Nat → Nat, tfa a match on le_big's held decide (65536 ≤ 65536 + 1) that a round decides, so that its
     evaluation holds an operation at an evaluated position and only the unread sort leaves the pair no hole.
   A refusal line, no transported line, the entry declared:
   - motive_proof (23988): the cast's motive abstracts the held 65536 + 1 inside the pair's type Fin (65536 + 1)
     and inside a proof by decide; the kernel refuses the pair's lemma and the argument keeps Lean's term.
   A chain of waits (README, "Transport of proof arguments across Nat literals"): a match, a fixpoint applied past
   its recursive index or a projection whose scrutinee, recursive argument or subject is itself one of these that
   waits on a held operation waits on it too, and each link contracts in the round after the held operation is
   replaced. The entries are the lines 26220 to 26671 of dumps/lean434/litarith.ndjson, imported after every
   other range of this test (the new lines add to no entry's cache, lemma name or part). Cast:
   - chain_case (26456): a match of Bool on a match of Bool on the held decide (256 ∣ 256 * 65536); chain_fix
     (26462): a match on isz's fixpoint, which waits on the held 65536 - 1; chain_proj (26468): a match on a
     projection whose subject is pb's fixpoint on the held 65536 - 1 (two links);
   - chain_1 (26488) and chain_2 (26501): -(4096 * 117349959766017) + 1 (and + 1 + 1) against its literal at Int,
     Int.add's match on Int.negOfNat's fixpoint, which waits on the held 4096 * 117349959766017, in two and three
     replacement rounds; chain_1 is the own entry of tests/litarith_chain.v;
   - chain_rounds_15 and chain_rounds_16 (26545, 26553): cz (gr 15 65536) and cz (gr 16 65536), cz's fixpoint on
     rounds_15's and rounds_16's term: in each of 15 and 16 replacement rounds gr's fixpoint waits on a new held
     x - 65536 and cz's on it (a chain of one link); the 16th round is max_rounds, and both places cast;
     chain_rounds_17 (26561): 17 rounds, the replacement field's lemma alone. The three are imported on their own
     at an Entry Timeout of 60 s;
   - guard_fix (26589): a fixpoint whose motive holds Tag 65536, its recursive argument cz's fixpoint waiting on
     the held 65536 - 1: a fixpoint is never guarded;
   - chain_refused_small (26653): ite's match on Decidable (0 ≤ 5000 * 14 - 1) over Int.decLe's chain on the held
     5000 * 14: a held decision (README), the one match with parameters that a chain may wait through (its
     proposition is closed and holds no term the round would hold), given its constructor at the round's end;
     before held decisions it was the third class and had no line.
   No line, the entry declared:
   - guard_65535, guard_65536, guard_65537 (26567, 26573, 26579): the same chain of one link under a match of
     Option (Tag v) for v = 65535, 65536, 65537: a chain read at a match whose type has parameters, other than a
     held decision, is the third class, whatever v; chain_motive (26659): K-motive's shape behind a chain at a
     match of Option Nat;
   - chain_unheld (26597): (cond (isz axN) 0 1, 65536 - 31) against the same first field with 65505, a fixpoint on
     an axiom: the inner call meets the axiom (the third class) before the outer link is read.
   A refusal line, no transported line, the entry declared:
   - chain_motive2 (26671): motive_proof's shape behind a chain at a match of Bool (no parameter): the chain waits,
     the cast's motive abstracts the held 65536 + 1 inside Fin (65536 + 1) and inside a proof by decide; the kernel
     refuses the pair's lemma and the argument keeps Lean's term.
   - G-a1 (lines 26672 to 26993, after every other range): the waiting operation, wait_op, wait_op_op,
     wait_fix_op, wait_dec_op (26853 to 26873): cast; wait_never, wait_unvalued (26881, 26889): no line; at 60 s,
     wait_rounds_15 to _17 (26931 to 26955) on gw, a chain whose terms stay small: 15 and 16 rounds both places
     cast, 17 the replacement field's lemma only; wait_cap (26964): its first place at the pair cap, the
     replacement field's lemma only (its import runs at Set Lean Transport Pair Cap 200000., the cap the row was
     written for: its first place needs 376,506 steps, less than the default cap; that line and the Unset after it
     carry #[warnings="-unknown-option"], so that the file runs as before on an importer without the option, its
     row of tests/lean434_features.txt); wait_nested (26993): a waiting operation
     inside a nested evaluation (nonneg_proof's, behind wnf, which only the nested evaluation unfolds), cast.
   tests/litarith_eval.expect checks the logs. *)
Set Warnings "+unknown-option".
Set Lean Error Mode "Skip".
Set Lean Entry Timeout 10.
Redirect "litarith_eval_lib.log" Lean Import "../dumps/lean434/litarith.ndjson" 1 23879.
Redirect "litarith_eval.log" Lean Import "../dumps/lean434/litarith.ndjson" 23890 24143.
Set Lean Entry Timeout 60.
Redirect "litarith_eval_rounds.log" Lean Import "../dumps/lean434/litarith.ndjson" 24143 24191.
Set Lean Entry Timeout 10.
Redirect "litarith_eval_type_fun_held.log" Lean Import "../dumps/lean434/litarith.ndjson" 25981 25998.
Redirect "litarith_eval_c_match_f.log" Lean Import "../dumps/lean434/litarith.ndjson" 26064 26077.

(* A chain of waits: the lines 26220 to 26671 of dumps/lean434/litarith.ndjson, after every other range of this
   test (every line of them but the theorem lines of tests/litarith_budget.v and tests/litarith_dvd.v). They come
   before every Check, so that a lemma a change of the pass loses cannot stop the file before these logs are made. *)
Redirect "litarith_eval_chain_0.log" Lean Import "../dumps/lean434/litarith.ndjson" 26220 26524.
Redirect "litarith_eval_chain_1.log" Lean Import "../dumps/lean434/litarith.ndjson" 26525 26537.
Set Lean Entry Timeout 60.
Redirect "litarith_eval_chain_2.log" Lean Import "../dumps/lean434/litarith.ndjson" 26538 26562.
Set Lean Entry Timeout 10.
Redirect "litarith_eval_chain_3.log" Lean Import "../dumps/lean434/litarith.ndjson" 26562 26603.
Redirect "litarith_eval_chain_4.log" Lean Import "../dumps/lean434/litarith.ndjson" 26604 26609.
Redirect "litarith_eval_chain_5.log" Lean Import "../dumps/lean434/litarith.ndjson" 26610 26672.
Redirect "litarith_eval_ga1_0.log" Lean Import "../dumps/lean434/litarith.ndjson" 26672 26747.
Redirect "litarith_eval_ga1_1.log" Lean Import "../dumps/lean434/litarith.ndjson" 26748 26755.
Redirect "litarith_eval_ga1_2.log" Lean Import "../dumps/lean434/litarith.ndjson" 26756 26763.
Redirect "litarith_eval_ga1_3.log" Lean Import "../dumps/lean434/litarith.ndjson" 26764 26771.
Redirect "litarith_eval_ga1_4.log" Lean Import "../dumps/lean434/litarith.ndjson" 26772 26779.
Redirect "litarith_eval_ga1_5.log" Lean Import "../dumps/lean434/litarith.ndjson" 26780 26787.
Redirect "litarith_eval_ga1_6.log" Lean Import "../dumps/lean434/litarith.ndjson" 26788 26795.
Redirect "litarith_eval_ga1_7.log" Lean Import "../dumps/lean434/litarith.ndjson" 26796 26931.
Set Lean Entry Timeout 60.
#[warnings="-unknown-option"] Set Lean Transport Pair Cap 200000.
Redirect "litarith_eval_ga1_8.log" Lean Import "../dumps/lean434/litarith.ndjson" 26931 26994.
#[warnings="-unknown-option"] Unset Lean Transport Pair Cap.
Redirect "litarith_eval_gp.log" Lean Import "../dumps/lean434/litarith.ndjson" 27232 27239.
Set Lean Entry Timeout 10.

(* Every lemma a cast above uses exists; a lemma the kernel refused was not declared. *)
Check RLI434L_c_match__nat_eq_2.
Check RLI434L_c_fix__nat_eq_1.
Check RLI434L_c_proj__nat_eq_1.
Check RLI434L_w_fix__nat_eq_3.
Check RLI434L_w_fix_dep__nat_eq_3.
Check RLI434L_w_match__nat_eq_2.
Check RLI434L_s_head__nat_eq_1.
Check RLI434L_s_param__nat_eq_1.
Check RLI434L_values_differ_l__nat_eq_1.
Check RLI434L_same_heads__nat_eq_1.
Check RLI434L_mpf_a__proof_1__s7s5ls8ll__nat_eq_1.
Check RLI434L_mpf_a__proof_2__s7s5ls8ll__nat_eq_1.
Check RLI434L_rounds_16__nat_eq_4.
Fail Check RLI434L_motive_proof__nat_eq_2.

(* Row V-heads: same_heads's lemma is the place inside, 65536 - 31 = 65505 at Nat, not the two sides at Option Nat
   (its statement names no Option); open_pair_l's place under the binder is the same pair, and uses that lemma. *)
Redirect "litarith_eval_same_heads.log" Check RLI434L_same_heads__nat_eq_1.

(* The lemmas of src/Lean.v that literal arithmetic adds: those on toN rely on nothing, the cast at any type,
   toN_of_eq and toN_of_add_eq only on the definitional UIP of eq (as every entry that names eq does): the whole
   output is that one line, so that an axiom any of the three picked up would show. The generated lemma of
   div_assume (27238: 4294967296 / 4096 against 1048576, the division tidy_big holds, in a smaller pair of its own:
   gcurl-table-g-p.md) holds that division, so it also relies on what Lean's Nat.div_eq_of_lt_le relies on
   (the sub-lemma of a held division, M7): the definitional UIP, and propext with the sort eliminations of Iff. *)
Definition litarith_toN_lemmas : unit := let _ := @toN_pred in let _ := @toN_sub in let _ := @toN_nat in
  let _ := @Nat_le_of_toN in let _ := @toN_fun in tt.
Redirect "litarith_eval_assumptions_toN.log" Print Assumptions litarith_toN_lemmas.
Definition litarith_uip_lemmas : unit := let _ := @toN_of_eq in let _ := @toN_of_add_eq in
  let _ := @sprop_transport_any in tt.
Redirect "litarith_eval_assumptions_uip.log" Print Assumptions litarith_uip_lemmas.
Redirect "litarith_eval_assumptions_held_div.log" Print Assumptions RLI434L_div_assume__nat_eq_2.
Redirect "litarith_eval_assumptions_div.log" Print Assumptions Nat_div_eq_of_lt_le.

(* Every lemma a cast of a chain uses exists; the lemma the kernel refused was not declared. *)
Check RLI434L_chain_case__nat_eq_1.
Check RLI434L_chain_fix__nat_eq_1.
Check RLI434L_chain_proj__nat_eq_1.
Check RLI434L_chain_1__nat_eq_4.
Check RLI434L_chain_2__nat_eq_3.
Check RLI434L_chain_rounds_15__nat_eq_1.
Check RLI434L_chain_rounds_16__nat_eq_1.
Check RLI434L_guard_fix__nat_eq_1.
Fail Check RLI434L_chain_motive2__nat_eq_1.
Check RLI434L_wait_op__nat_eq_2.
Check RLI434L_wait_op_op__nat_eq_2.
Check RLI434L_wait_fix_op__nat_eq_1.
Check RLI434L_wait_dec_op__nat_eq_1.
Check RLI434L_wait_rounds_15__nat_eq_1.
Check RLI434L_wait_rounds_16__nat_eq_1.
Check RLI434L_wait_nested__nat_eq_3.
Check RLI434L_div_assume__nat_eq_2.
