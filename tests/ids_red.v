From LeanImport Require Import Lean.

(* The Rocq ids (README.md, "Rocq ids") on the red export dumps/lean434/ids.ndjson and the text export
   dumps/ids_text_bad: rows E-*, I-1, J-share, J-order, J-absent, J-axiom, J-before-1, J-before-2, J-sprop, J-nonprim,
   J-private, K-*, S-rocq, S-prop, S-flags, P2, P3, U1, P-pass (a) and E-anon of the naming table, section 2.
   tests/ids_red.expect checks the logs; Lean Print Ids fails when one id names two constants. *)
Set Lean Error Mode "Skip".
(* S-flags: the import's types get no case analysis scheme, and the option is the user's again after it. *)
Set Case Analysis Schemes.
Redirect "ids_red.log" Lean Import "../dumps/lean434/ids.ndjson".
(* The fix's red case, before any command its parent source lacks (--revert-fix): row E-lead, the first object
   whose id the parent's names could not give (they cleaned RLIN.«A».«_b» and RLIN.«A_».b both to RLIN_A__b). *)
(* r5 error: The reference RLIN_A__b__s4s1s2l was not found *)
Check RLIN_A__b__s4s1s2l.
Redirect "ids_red_text.log" Lean Import "../dumps/ids_text_bad".
Redirect "ids_red_case.log" Test Case Analysis Schemes.
Unset Case Analysis Schemes.
Redirect "ids_red_map.log" Lean Print Ids.

(* E-*, I-1 *)
Check RLIN_A__b__s4s2ls1.
Check RLIN_ofNat_inj__s4s5s3.
Check RLIN_ofNat_inj.
Check RLIN_Foo_x_inst1.
Check RLIN_Foo_x__i1.
Check RLIN_low_add__s4s3s3.
Check RLIN_low_add.
Check RLIN_a__at____at____s4s13allll.
Check RLIN_a__at____at____s4s13lllla.
Check RLIN_a__at__b__s4s8a.
Check RLIN_a__q__s4s4q.
Check RLIN_a__B__s4s4b.
Check RLIN_a__bsb__s4s6k.
Check RLIN_a__fsb__s4s6f.
Check RLIN_a__vb__s4s5v.
Check RLIN_a__ob__s4s5o.
Check RLIN_a__co__s4s5c.
Check RLIN_a__co__s4s5d.
Check RLIN_a__eqb__s4s6e.
Check RLIN__UU03b1___s4s8u.
Check RLIN_x_UU1d538___s4s10u.
Check _private_RLI434Ids0_RLIN_pv__s8ls9n1s4s2.
Check RLIN_a__x2bb__s4s7x.
Check RLIN_T_lift_rec__s4s1s8l.
Check RLIN_A12__s4s2n1.
Check RLIN_A12__s4s1n2.
(* J-share, J-order: each Lean projection function is its structure's projection. *)
Check RLINP_x.
Check RLINQ_x.
(* J-absent *)
Check RLIN_Pu_u.
(* J-axiom *)
Check RLINA_x.
Check RLINA__m0.
(* J-before-1, J-before-2 and P-pass (a) *)
Check RLIN_W_v.
Check RLIN_W__m0.
Check RLIN_W2_v.
Check RLIN_W2__m0.
(* J-sprop, J-nonprim *)
Check RLIN_Pr_h1.
Check RLIN_Tp_h.
(* J-private *)
Check RLIN_Pv_x.
Check _private_RLI434Ids0_RLIN_Pv_x__s8ls9n1s4s2s1.
(* K-* *)
Check RLIN_K__m0.
Check RLIN_K__m1.
Check RLIN_K__m2.
Check RLIN_K_x.
Check RLIN_K_mk.
Check RLIN_K_rec__s4s1s3.
(* S-rocq, S-prop, S-flags: the import's schemes, and Rocq's own eliminators of RLIN.T *)
Check RLIN_T_rec__s4s1s3.
Check RLIN_T_rec__s4s1s3i1.
Check RLIN_Or2_rec__s4s3s3.
Check RLIN_T_rect.
Check RLIN_T_rec.
Fail Check RLIN_T_case.
(* P3, U1: the text export goes on after its refused lines *)
Check RLINTextOk.
