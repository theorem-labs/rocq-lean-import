From LeanImport Require Import Lean.

(* Dependent places in cast motives (README, "Transport of proof arguments across Nat literals"). Each theorem of
   dumps/lean434/src/RLI434DepCast.lean (dumps/lean434/depcast.ndjson, one per class below) passes a proof of
   Q 65536 a where Q 65536 d is expected; a and d differ at pairs of closed terms (a hole: eK against cK, or a width
   ewK against cwK). The pass casts each hole along a lemma unless a motive over it would put a term where its type no
   longer fits: then the hole is dropped, its places keep Lean's terms, and when no hole is left the argument is
   left to the kernel (no cast, and no value the kernel refuses). One line per theorem in tests/litarith_depcast.expect.
   - A hole that no later argument's type names (dc_free); a condition alone, its Decidable instance the same term
     (dc_keep, with Nat and Bool comparisons dc_nat and dc_bool): dropped; the condition and the instance at the same
     place (dc_same, dc_nest, and the instances declared as DecidableEq Bool and Nat: dc_beq, dc_neq): one cast; the
     instance at another place (dc_other, dc_beqx): both dropped; dite, whose branches' types also name the condition
     (dc_dsame, dc_two); a BitVec width in the type and in the value (dc_bv); no hole (dc_none); a hole under a
     binder (dc_binder); two arguments or two holes of one argument (dc_pair, dc_mixed: only the independent hole
     casts).
   - A bound variable's declared type (dc_var, dc_varx), a bound variable or a variable of the entry as a head (dc_head,
     dc_heads, dc_outer, dc_fdom, dc_fdomx), a lambda's body (dc_lam, dc_lamx), a let's body, value and declared type
     (dc_letb, dc_letbx, dc_letv, dc_letd), a partial application (dc_part), an instance over two earlier arguments
     (dc_union), a constructor and an inductive type as heads (dc_ctor, dc_ind).
   - More arguments than exposed products (`id f x`): substituting an unchanged type argument exposes the extra
     product. The shared width of dc_more still casts; dc_morex drops the unshared width instead of building an
     ill-typed motive. The separate log for dc_morex witnesses the base's refusal.
   - A primitive projection's result type is unread (dc_proj); the pass still walks the subject (dc_pwalk).
     A Boolean match is a recursor application: the pass reads its result type (dc_match) and walks the branch
     with a hole-typed variable (dc_mbody). Beta normalization removes the redex head in dc_redex. In dc_bpart,
     the remaining domain of a partially applied bound function carries the hole. In dc_letparam, the type
     argument refers to a local let that carries a hole, so the retry does not substitute it.
   The last lines check that the lemmas of dc_nest, dc_mixed and dc_union are those of the pairs that cast. *)
Set Warnings "+unknown-option".
Set Lean Error Mode "Skip".
Set Lean Entry Timeout 10.
Set Lean Transport Check Charges.
Set Printing Width 10000.
Redirect "litarith_depcast.log" Lean Import "../dumps/lean434/depcast.ndjson" 1 20756.
Redirect "litarith_depcast_morex.log" Lean Import "../dumps/lean434/depcast.ndjson" 20756 20757.
Redirect "litarith_depcast_late.log" Lean Import "../dumps/lean434/depcast.ndjson" 20757.
(* r5 log: "litarith_depcast.log" line 18659: RLI434DC.dc_binder: the transported value is refused *)
(* r5 log: "litarith_depcast_morex.log" line 20756: RLI434DC.dc_morex: the transported value is refused *)
(* r5 error: The reference RLI434DC_dc_pair was not found *)
Check RLI434DC_dc_pair.
Check RLI434DC_dc_mixed.
Redirect "litarith_depcast_nest.log" Check RLI434DC_dc_nest__nat_eq_3.
Redirect "litarith_depcast_pair.log" Check RLI434DC_dc_pair__nat_eq_3.
Redirect "litarith_depcast_union3.log" Check RLI434DC_dc_union__nat_eq_3.
Redirect "litarith_depcast_union4.log" Check RLI434DC_dc_union__nat_eq_4.
