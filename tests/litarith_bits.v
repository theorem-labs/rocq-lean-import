From LeanImport Require Import Lean.

(* Literal arithmetic's held Nat.shiftLeft and Nat.lor, the value path of the Fin case and its rule for the bound of a
   chain through a record (README, "Transport of proof arguments across Nat literals"): dumps/lean434/bits.ndjson,
   the theorems and definitions of dumps/lean434/src/RLI434Bits.lean, imported under the head's limits. Each row
   passes a proof of Q 65536 a where Q 65536 d is expected, Q an axiom. A row that casts has its transported line; a
   row with no cast has no line and its entry is declared; a skipped row is stopped by the Entry Timeout in the
   kernel's own check of the entry, which no lemma shortens.
   - Held Nat.shiftLeft, as <<< and as the function: a cast from an operand or a value of 65536 on (shl_a65536 31166,
     shl_a65538, shl_p16 31204, shl_p17, shl_o65536 31238, shl_o65537, shl_v65535 31261, shl_fun_65536 31288,
     shl_cls_65536 31290), at 2 ^ 32 - 1, 2 ^ 32 and 2 ^ 32 + 1 and around them (shl_t32_*, 31302 to 31407), of a first
     operand 0 shifted by 65536 or more (shl_z_0_65536 31427, shl_z_0_2e32 31433) and at results of 33 to 1024 bits
     (shl_w_*, 31447 to 31505); no cast below 65536 (shl_a65534 31154, shl_p15 31194, shl_o65535 31231, shl_small
     31281, shl_z_0_0 31415, shl_z_0_65535 31421, shl_z_5_0 31445). A result of more than 1024 bits has no lemma:
     shl_r_1_1024 (31520) and shl_r_3_1023 (31531) are skipped.
   - Held Nat.lor, as ||| and as the function, of a first operand that is 0 or has at least as many trailing zero
     bits as the second has bits: a cast (or_b_65536_0 31545, or_b_0_65536 31552, or_b_65536_1 31558,
     or_b_65536_65535 31569, or_b_131072_65535 31581, or_b_131072_65536 31592; at 2 ^ 32, or_t32_m1_0 31599 to
     or_t32_p0_1 31630 and or_t32_hi_lo 31655; or_z_0_2e32 31679, or_z_2e32_0 31681, or_z_0_2e64 31687;
     or_w_1s64_255 31699, or_w_0s64_1s64 31713, or_w_1s32_m1 31720; or_form_fun 31732, or_form_cls 31738; the shape
     of BitVec.append, (x <<< 16) ||| y: or_n_hi_lo 31761, or_n_hi_lo2 31777, or_n_small 31801, and under a held +
     or_in_add 31813); no cast below 65536 (or_b_65535_0 31538, or_z_0_0 31667, or_z_0_65535 31673, and in the slow
     section or_b_65535_65535 33113 and or_b_32768_32768 33120). Any other ||| of 65536 or more has no lemma:
     or_t32_p0_p0 (31636), or_t32_p0_p1 (31642), or_t32_m1_m1 (31648), or_t32_hi_lo2 (31661), or_w_1s64_1s64 (31705)
     and or_r_big (31745) are skipped; or_b_65536_65536 (33100) and or_b_65537_1 (33107) import with no cast.
   - Neither is held in a definition of data: data_or (33319), data_or_add (33507) and data_or_mul (33526) import
     with no cast and data_bv (32042) is skipped, where the same pairs in a proposition cast (prop_or 33321,
     prop_or_add 33509, prop_or_mul 33530, prop_bv 32046). data_shl (31998) and data_shl_add (33035) cast as
     prop_shl (32002) and prop_shl_add (33039) do, through the held Nat.mul that Nat.shiftLeft unfolds to in any
     entry; data_def_k, data_def_s and data_def_o (32022 to 32026) are definitions with no proof argument.
   - No free variable (open_shl 31940, open_or 31957, open_cmp 31972, open_half 31987) and no operand without a
     value (cmp_unval 32061, shl_unval 32075, or_unval 32089, an axiom): no cast.
   - No certificate for Nat.beq or Nat.ble on a large operand: cmp_held_left (31917), prop_cmp (32019), data_cmp
     (32015), cond_beq_big (32143), cmp_rep (32195), planted_beq (32324), planted_ble (32332), or_in_beq (33174),
     cmp_bits_op (33310) and cond_or_big (33332) import with no cast; shl_in_ble (31832) and cmp_pow (31925) are
     skipped. shl_rep (32214) and or_rep (32227), the same held operation twice in a pair, and planted_shl (32308)
     and planted_or (32316), through a wrapper of the function, cast. gcd_65534, gcd_65535 and gcd_65536 (32239 to
     32259) and w_1024, w_1025 and w_4 (32383 to 32438, a held shift under a record whose parameters differ in
     form) import with no cast, as before this rule.
   - The Fin value path, a pair of two BitVec 32 whose values the Fin case does not read: a cast, its lemma the
     equality of the two values at Nat, at 65536 and 65537 on the argument's side, the expected side and both
     (fv_a_65536 32454, fv_d_65536 32466, fv_b_65536 32481, fv_a_65537 32497, fv_d_65537 32509, fv_b_65537 32523),
     with one side read and one not (fv_mix_a 32540, fv_mix_d 32552), at 2 ^ 32 - 1 (fv_2e32m1 32572), across the
     wrap at 2 ^ 32 (fv_wrap 32588), through two records (fv_u32 32605, UInt32), at a Fin itself (fv_fin 32635), and
     of two different definitions of one value (fv_diff 32663; tests/litarith_bits_planted.v has the row of two
     different values). fv_same (32649), whose two values are the same term, is evaluated as before and skipped. At
     65535 the Fin case reads the values itself, its lemma through the unary literal: fv_a_65535 (33347), fv_d_65535
     (33359) and fv_b_65535 (33373) cast in the slow section. The BitVec.append rows, 8-bit bytes to 32-bit halves,
     cast: bv_asm2_s (31860), bv_asm4_s (31882), bv_asm4_s_tonat (31889), bv_app_s_16_16 (31908), and in the slow
     section bv_asm2_ff (33184), bv_asm2_lo (33195), bv_asm4_a (33204), bv_asm4_b (33218), bv_asm4_tonat (33224),
     bv_app_16_16 (33231), bv_app_32_32 (33255), bv_app_32_0 (33268), bv_app_0_32 (33277), bv_app_1_32 (33286),
     bv_app_p1 (33294), or_n_bytes (33145) and or_n_bytes2 (33167).
   - The bound of a chain through a record, two applications of one constant to arguments that are the same by the
     rule: a cast for BitVec (16 + 16) against BitVec 32 (fb_form 32677), BitVec (8 + 8) against BitVec 16 (fb_small
     32698), 2 ^ (16 + 16) * 2 ^ (16 + 16) against 2 ^ 32 * 2 ^ 32 (fb_deep 32771), 2 ^ a against 2 ^ b for two
     constants of the value 64, 1023 and 1024 (fw_64 32889, fw_1023 32932, fw_1024 32975) and 2 ^ 6 against 64, by
     the value (fw_pow6 33498, slow section); no cast for two constants of the value 1025 (fw_1025 33018) nor for a
     literal against a power (fb2_lit 33092: 4096 against 2 ^ 12). The bound of a Fin itself and a parameter of a
     record are no Fin place: fb_raw_form (32797) and fb_raw_deep (32823) are skipped, and fb_param (33433) imports
     with no cast, the kernel refusing its generated lemma as before this rule.
   The limits: 14 rows are skipped in the 5 s section, and the log has the Entry Timeout's line. Every other row of
   that section takes at most 0.8 s (Time, the importer this suite builds). The slow section runs at an Entry Timeout
   of 60 s: its rows take 1.6 to 12.1 s (cmp_bits_op 12.1 s, fv_b_65535 8.5 s, bv_asm4_b 6.7 s; or_b_65536_65536
   5.3 s and or_b_65535_65535 4.4 s, with no cast, which a limit of 5 s stops in one run and not in the next).
   tests/litarith_bits.expect checks the logs. *)
Set Warnings "+unknown-option".
Set Lean Error Mode "Skip".
Set Lean Entry Timeout 10.
Redirect "litarith_bits_lib.log" Lean Import "../dumps/lean434/bits.ndjson" 1 31154.
Set Lean Entry Timeout 5.
Redirect "litarith_bits.log" Lean Import "../dumps/lean434/bits.ndjson" 31154 33094.
Set Lean Entry Timeout 60.
Redirect "litarith_bits_slow.log" Lean Import "../dumps/lean434/bits.ndjson" 33094 33532.

(* r5 error: The reference RLI434BT_shl_o65536__nat_eq_2 was not found *)
Check RLI434BT_shl_o65536__nat_eq_2.

(* What the lemmas rely on, each Print Assumptions output pinned whole. A lemma of a held Nat.shiftLeft
   (shl_o65536's, 65536 <<< 0) relies on the definitional UIP of Lean's eq and on nothing else, as the other
   certificates do. A lemma of a held Nat.lor (or_b_65536_0's) is built on the export's
   Nat.two_pow_add_eq_or_of_lt, so it relies on what that theorem relies on: the definitional UIP, the sort
   eliminations of Iff, Acc, WellFounded and Subsingleton, and the axioms propext and Quot_sound, and no other
   axiom. Lean's own Nat.two_pow_add_eq_or_of_lt (Init) carries the same two axioms (#print axioms: propext,
   Quot.sound), as does the proof of its statement in dumps/lean434/src/RLI434BitsOr.lean that this export holds
   under its name. toN_shiftLeft of src/Lean.v relies on nothing. *)
Redirect "litarith_bits_assumptions_shl.log" Print Assumptions RLI434BT_shl_o65536__nat_eq_2.
Redirect "litarith_bits_assumptions_or.log" Print Assumptions RLI434BT_or_b_65536_0__nat_eq_2.
Redirect "litarith_bits_assumptions_toN.log" Print Assumptions toN_shiftLeft.
