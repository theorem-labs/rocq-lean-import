From LeanImport Require Import Lean.

(* Literal arithmetic's Nat.gcd (the Gcd row: its value certified from Lean's own Nat.gcd_rec, Nat.gcd_zero_left and
   Nat.gcd_zero_right, read by name from the import's own map) and the one exception to rule E's hidden-operand guard
   (README, "Transport of proof arguments across Nat literals"). The guard is a kernel-time heuristic, not a
   soundness guard: it keeps the kernel from redoing, without the evaluator's shortcuts, an operand's evaluation that
   no recorded step shows. The exception waives it for Nat.gcd in three states: held (certified in that round, the
   kernel converts the operands under Nat.gcd), waiting (certified in a later round, once its operands value) and
   computed below 65536 (replaced by its literal and reduced directly by the kernel); every other operation and
   comparison still sets the guard.
   dumps/lean434/litarith_gcd.ndjson (dumps/lean434/src/RLI434Gcd.lean), litarith_gcd_miss.ndjson (the same source
   exported without Nat.gcd_rec: the Gcd row is off, with a log line that names the lemma, and Nat.gcd is
   unfolded), and planted exports, each of which declares a lemma under a Lean name with another statement than
   Lean's, which the gate reads from the declaration and refuses, naming the lemma and Lean's statement in the
   line (so no certificate is built from it, and the kernel is never asked to decide it by unfolding Nat.gcd), each imported through rounds (lines 1 to 20086, stopping before both_zero at 20091 and the 2^64 rows whose
   certificate the planted lemma removes, so the pass falls back to the kernel's unary reduction and the entry ends at
   the entry limit): litarith_gcd_refused.ndjson (a planted Nat.gcd_zero_left whose zero is 5),
   litarith_gcd_type.ndjson (a planted Nat.gcd_zero_right whose right side is 0), litarith_gcd_roundl.ndjson and
   litarith_gcd_roundr.ndjson (a planted Nat.gcd_rec whose left side has its operands swapped, and one whose right
   side is gcd (n % m) n): the gate refuses the statement of each, so the row is off and the pass goes on with Nat.gcd
   unfolded.
   - The certificate: a zero on each side (z_left, z_right, and the computed-zero casts z_cast_l, z_cast_r), one,
     equal, coprime, Euclid rounds, both zero, 2^64 operands (big_zero_l, big_zero_r, big_round);
   - The hold boundary: an operand at 65,535 (computed), 65,536 and 65,537 (held) on each side;
   - No value: an axiom operand (absent) and a 1,025-bit operand (bits_1025) stay as they are;
   - Under a binder (binder) and at a type (at_type), each with operands of its own, so that the certificate is built
     and not read from the equality cache; a % inside (mod_in_gcd) and around (gcd_in_mod) a gcd;
   - Inside the exception: a held gcd whose operand g0 3 is evaluated inside one head step (e_gcd), the corpus fold shape
     (e_fold, e_fold_mul), a gcd over a second operation computed directly (e_two_direct) or held (e_two_held), a gcd
     computed directly whose equation the other side holds (e_gcd_small: 3 against 70000), a gcd that waits
     (e_gcd_wait): each side gets a lemma; and a comparison over a held gcd (e_cmp), whose side casts under every arm;
   - Outside the exception (the guard declines; no lemma for the side): the nearest cases, the other operations of the
     same shape, a held + (e_add), / (e_div) and % (e_mod), each evaluating g0 3 inside one head step, and the same three
     operations over a held gcd (e_add_gcd, e_div_gcd, e_mod_gcd: the inner gcd is certified, the outer operation is not
     exempt). A mutant that widens the exception to any operation turns these rows red;
   - litarith_gcd_miss.ndjson: the log line "the Gcd row is off: the export declares no Nat.gcd_rec; Nat.gcd is unfolded"
     appears once in each entry that unfolds a Nat.gcd (litarith_gcd_miss_one.log is the exact log of the first entry:
     a line repeated within the entry shows only there), and the gcds are unfolded (e_gcd casts by unfolding, p_round
     stops at the step budget);
   - the planted exports: see tests/litarith_gcd.expect. The five 1 20087 imports stop after rounds (line 20,085, before
     both_zero at 20,091), and litarith_gcd_badmoddiv.ndjson ends at z_left (line 20,016), all before the p_zero_left,
     p_zero_right and p_round rows of RLI434Gcd.lean (read by the whole-file imports of litarith_gcd and litarith_gcd_miss);
   - the exact log litarith_gcd_miss_one.log holds the line number of its own Redirect below, in the "File ... line N,
     characters" line of the importer's warning that it skips the export's second declaration of Quot: a change that
     moves that Redirect changes the log, and its .expect line;
   - the three exports whose gate refuses a lemma by its statement or by its absence: litarith_gcd_comm.ndjson
     (a Nat.gcd_rec of the shape of Lean's Nat.gcd_comm, whose rounds would never decrease), and
     litarith_gcd_nomod.ndjson and litarith_gcd_nodiv.ndjson (the same source and names without Nat.mod_add_div
     and without Nat.div_eq_of_lt_le, which a round's % and / need): the row is off in each, with a line that
     names the lemma, and the pass goes on with Nat.gcd unfolded;
   - Print Assumptions of the certificate and exception rows: no new axiom beyond Lean's own.
   tests/litarith_gcd.expect checks the logs. *)
Set Warnings "+unknown-option".
Set Lean Error Mode "Skip".
Set Lean Entry Timeout 10.
Set Lean Transport Check Charges.
Redirect "litarith_gcd_check.log" Succeed Lean Import "../dumps/lean434/litarith_gcd.ndjson".
Unset Lean Transport Check Charges.
Redirect "litarith_gcd_miss.log" Succeed Lean Import "../dumps/lean434/litarith_gcd_miss.ndjson".
Redirect "litarith_gcd_miss_one.log" Succeed Lean Import "../dumps/lean434/litarith_gcd_miss.ndjson" 1 19779.
Redirect "litarith_gcd_refused.log" Succeed Lean Import "../dumps/lean434/litarith_gcd_refused.ndjson" 1 20087.
Redirect "litarith_gcd_type.log" Succeed Lean Import "../dumps/lean434/litarith_gcd_type.ndjson" 1 20087.
Redirect "litarith_gcd_roundl.log" Succeed Lean Import "../dumps/lean434/litarith_gcd_roundl.ndjson" 1 20087.
Redirect "litarith_gcd_roundr.log" Succeed Lean Import "../dumps/lean434/litarith_gcd_roundr.ndjson" 1 20087.
Redirect "litarith_gcd_comm.log" Succeed Lean Import "../dumps/lean434/litarith_gcd_comm.ndjson" 1 20087.
Redirect "litarith_gcd_nomod.log" Succeed Lean Import "../dumps/lean434/litarith_gcd_nomod.ndjson" 1 19300.
Redirect "litarith_gcd_nodiv.log" Succeed Lean Import "../dumps/lean434/litarith_gcd_nodiv.ndjson" 1 16300.
(* Both Nat.mod_add_div and Nat.div_eq_of_lt_le present with wrong statements: the gate reports both on z_left
   and keeps the Gcd row off (Nat.gcd is unfolded). *)
Redirect "litarith_gcd_badmoddiv.log" Succeed Lean Import "../dumps/lean434/litarith_gcd_badmoddiv.ndjson".
Redirect "litarith_gcd.log" Lean Import "../dumps/lean434/litarith_gcd.ndjson".

(* Every lemma a cast above uses exists; a lemma the guard declined was not declared. *)
(* r5 error: The reference RLI434G_z_left__nat_eq_2 was not found *)
Check RLI434G_z_left__nat_eq_2.
Check RLI434G_z_right__nat_eq_2.
Check RLI434G_z_cast_l__nat_eq_2.
Check RLI434G_z_cast_r__nat_eq_2.
Check RLI434G_rounds__nat_eq_2.
Check RLI434G_binder__nat_eq_2.
Check RLI434G_at_type__nat_eq_2.
Check RLI434G_e_gcd__nat_eq_7.
Check RLI434G_e_fold__nat_eq_5.
Check RLI434G_e_fold_mul__nat_eq_4.
Check RLI434G_e_two_direct__nat_eq_5.
Check RLI434G_e_two_held__nat_eq_5.
Check RLI434G_e_gcd_small__nat_eq_4.
Check RLI434G_e_gcd_wait__nat_eq_3.
Check RLI434G_e_cmp__nat_eq_3.
(* The rows outside the exception get no lemma; the widening mutant casts them (the ids it gives are these). *)
Fail Check RLI434G_e_add__nat_eq_5.
Fail Check RLI434G_e_div__nat_eq_4.
Fail Check RLI434G_e_mod__nat_eq_5.
Fail Check RLI434G_e_add_gcd__nat_eq_5.
Fail Check RLI434G_e_div_gcd__nat_eq_4.
Fail Check RLI434G_e_mod_gcd__nat_eq_4.

(* The certificate relies on what Lean's Nat.gcd lemmas rely on; no new axiom. *)
Redirect "litarith_gcd_pa_z_left.log" Print Assumptions RLI434G_z_left.
Redirect "litarith_gcd_pa_rounds.log" Print Assumptions RLI434G_rounds.
Redirect "litarith_gcd_pa_e_gcd.log" Print Assumptions RLI434G_e_gcd.
Redirect "litarith_gcd_pa_e_fold.log" Print Assumptions RLI434G_e_fold.
Redirect "litarith_gcd_pa_e_fold_mul.log" Print Assumptions RLI434G_e_fold_mul.
Redirect "litarith_gcd_pa_e_two_direct.log" Print Assumptions RLI434G_e_two_direct.
Redirect "litarith_gcd_pa_e_two_held.log" Print Assumptions RLI434G_e_two_held.
Redirect "litarith_gcd_pa_e_gcd_small.log" Print Assumptions RLI434G_e_gcd_small.
Redirect "litarith_gcd_pa_e_gcd_wait.log" Print Assumptions RLI434G_e_gcd_wait.
