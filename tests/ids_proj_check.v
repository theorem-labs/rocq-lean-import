From LeanImport Require Import Lean.

(* Regression coverage for R4 bound-name projection checks (bind_projection):
   each malformed projection fixture is refused under Skip with Succeed rolling
   back its changes so later cases remain independent and --revert-fix reaches
   tests/ids_proj_check.expect on the parent source. Each refusal names
   RLIN.Wk.v (or RLIN.WkL.v under lazy instantiation) and the refusal class.
   The valid import runs upfront under Fail on RLIN.Wk.{u} so both instance 0
   and nonzero instance 1 are bound and inspected via Lean Print Ids. *)
Set Lean Error Mode "Skip".

(* B2: missing constant in an earlier lambda domain of body. *)
(* r5 assertion missing: "ids_proj_missing_domain.log" Skipping: Error at line 93 (for RLIN.Wk.v) *)
(* r5 log: "ids_proj_missing_domain.log" line 93: RLIN.Wk.v *)
(* r5 log: "ids_proj_missing_domain.log" Done! *)
Redirect "ids_proj_missing_domain.log" Succeed Lean Import "../dumps/lean434/ids_proj_missing_domain.ndjson".

(* B3: ill-typed earlier lambda domain of body. *)
Redirect "ids_proj_bad_domain.log" Succeed Lean Import "../dumps/lean434/ids_proj_bad_domain.ndjson".

(* B4: ill-typed beta-redex as declared projection type. *)
Redirect "ids_proj_illtyped_ty_redex.log" Succeed Lean Import "../dumps/lean434/ids_proj_illtyped_ty_redex.ndjson".

(* B5: undeclared universe in an earlier lambda domain of body. *)
Redirect "ids_proj_bad_univ.log" Succeed Lean Import "../dumps/lean434/ids_proj_bad_univ.ndjson".

(* B6: well-typed body with a strictly narrower domain (Type 0 vs Sort u). *)
Redirect "ids_proj_narrow_domain.log" Succeed Lean Import "../dumps/lean434/ids_proj_narrow_domain.ndjson".

(* B1: valid projection import with upfront instantiation (instances 0 and 1).
   Runs on clean state after Succeed rollbacks before the lazy B8 scenario saves
   entries into the importer state. *)
Set Lean Error Mode "Fail".
Set Lean Upfront Instantiation.
Redirect "ids_proj_valid.log" Lean Import "../dumps/lean434/ids_proj_valid.ndjson".
Unset Lean Upfront Instantiation.
Check RLIN_Wk_v.
Check RLIN_Wk_v__i1.
Redirect "ids_proj_valid_map.log" Lean Print Ids.

(* B8: lazy instantiation triggered by RLIN.use_bad refuses RLIN.WkL.v explicitly.
   Use a fresh structure name RLIN.WkL inside ids_proj_lazy_bad_domain.ndjson
   so it does not collide with RLIN.Wk declared above. *)
Set Lean Error Mode "Skip".
Set Lean Lazy Instantiation.
Redirect "ids_proj_lazy_save.log" Lean Import "../dumps/lean434/ids_proj_lazy_bad_domain.ndjson" 1 92.
Unset Lean Lazy Instantiation.
Redirect "ids_proj_lazy_bad_domain.log" Succeed Lean Import "../dumps/lean434/ids_proj_lazy_bad_domain.ndjson" 92.
