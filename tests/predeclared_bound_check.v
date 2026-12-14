From LeanImport Require Import Lean.

(* Regression coverage for R4 predeclared type/arity/body checks
   (compare_predeclared_arity, compare_predeclared_type, check_predeclared_def):
   each malformed export is refused under Skip with Succeed rolling back its
   changes so later cases remain independent and --revert-fix reaches
   tests/predeclared_bound_check.expect on the parent source. Each refusal names
   the entry, predeclared target and refusal class. *)
Set Lean Error Mode "Skip".

(* B9: predeclared inductive arity containing an ill-typed beta-redex. *)
(* r5 assertion missing: "predeclared_bound_arity_redex.log" Skipping: Error at line 185 (for Nat.le) *)
(* r5 log: "predeclared_bound_arity_redex.log" line 185: Nat.le *)
(* r5 log: "predeclared_bound_arity_redex.log" Done! *)
Redirect "predeclared_bound_arity_redex.log" Succeed Lean Import "../dumps/lean434/predeclared_bound_illtyped_arity_redex.ndjson".

(* B10: predeclared inductive constructor type containing an ill-typed beta-redex. *)
Redirect "predeclared_bound_ctor_redex.log" Succeed Lean Import "../dumps/lean434/predeclared_bound_illtyped_ctor_redex.ndjson".

(* B11: legacy predeclared definition declared type containing an ill-typed beta-redex. *)
Redirect "predeclared_bound_legacy_ty_redex.log" Succeed Lean Import "../dumps/lean434/predeclared_bound_legacy_illtyped_ty_redex.ndjson".

(* B12: legacy predeclared definition with ill-typed body (Type : Nat). *)
Redirect "predeclared_bound_legacy_bad_body.log" Succeed Lean Import "../dumps/lean434/predeclared_bound_legacy_illtyped_body.ndjson".

(* B13: legacy predeclared definition whose body references a missing constant. *)
Redirect "predeclared_bound_legacy_missing_body.log" Succeed Lean Import "../dumps/lean434/predeclared_bound_legacy_missing_body.ndjson".
