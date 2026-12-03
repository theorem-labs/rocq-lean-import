From LeanImport Require Import Lean.

(* A type in Prop that Lean's kernel squashes is squashed in Rocq too (README, "Subsingletons").
   dumps/lean434/squash.ndjson (src/RLI434Squash.lean, exported with Lean v4.34.0 and lean4export 076e8e57) holds:
   - T, a Prop whose one field has type K T, K : Prop -> Type reducing to Two, a type of two constructors: Lean's
     kernel accepts it and squashes it (elim_only_at_universe_zero exempts no field that mentions the type), so T's
     recursor is the one scheme into Prop;
   - Binder, the same under a binder (the field has type Nat -> K Binder): squashed too;
   - BinderProp, whose field Nat -> BinderProp is in Prop, and Forced, whose field n is an argument of its result
     type, keep both schemes; BoxProp, whose field n is not an argument of its result type, and TwoProp, with two
     constructors, are squashed;
   - Lean's own Acc, Eq, And, True and False, and one proof of each that eliminates into Type, which Lean permits
     (useEq, accSize, andSize, trueSize, falseSize): they import and check, so a fix that squashed one of the five
     types makes this test fail.
   tests/squashify.expect checks the logs; tests/squashify_match.v refuses the match of T into K T. Both tests
   run on the tree of 5234af56 too, where the importer's ids of schemes differ: only the texts of
   tests/squashify.expect and tests/squashify_match.expect name them. *)
Set Lean Error Mode "Fail".
Redirect "squashify_import.log" Lean Import "../dumps/lean434/squash.ndjson".

(* What each type relies on: no unchecked eliminations for a squashed type. *)
(* r5 assertion: "squashify_assumptions_T.log" RLI434Sq_T relies on unchecked sort eliminations. *)
Redirect "squashify_assumptions_T.log" Print Assumptions RLI434Sq_T.
Redirect "squashify_assumptions_T_mk.log" Print Assumptions RLI434Sq_T_mk.
Redirect "squashify_assumptions_Binder.log" Print Assumptions RLI434Sq_Binder.
Redirect "squashify_assumptions_BinderProp.log" Print Assumptions RLI434Sq_BinderProp.
Redirect "squashify_assumptions_Forced.log" Print Assumptions RLI434Sq_Forced.
Redirect "squashify_assumptions_BoxProp.log" Print Assumptions RLI434Sq_BoxProp.
Redirect "squashify_assumptions_TwoProp.log" Print Assumptions RLI434Sq_TwoProp.

(* The schemes of each type: the SProp scheme alone for a squashed type, both for the others. *)
Redirect "squashify_schemes_T.log" Search RLI434Sq_T.
Redirect "squashify_schemes_Binder.log" Search RLI434Sq_Binder.
Redirect "squashify_schemes_BinderProp.log" Search RLI434Sq_BinderProp.
Redirect "squashify_schemes_Forced.log" Search RLI434Sq_Forced.
Redirect "squashify_schemes_BoxProp.log" Search RLI434Sq_BoxProp.
Redirect "squashify_schemes_TwoProp.log" Search RLI434Sq_TwoProp.

(* Lean's own types keep their schemes into any sort: both schemes of each exist (the Type one is the first), and the
   proofs above, which use the Type scheme, were imported and checked. *)
Redirect "squashify_known_Acc.log" Search Acc.
Redirect "squashify_known_Eq.log" Search LeanImport.Lean.eq.
Redirect "squashify_known_And.log" Search And.
Redirect "squashify_known_True.log" Search True.
Redirect "squashify_known_False.log" Search False.
Redirect "squashify_assumptions_accSize.log" Print Assumptions RLI434Sq_accSize.
Redirect "squashify_assumptions_useEq.log" Print Assumptions RLI434Sq_useEq.
Redirect "squashify_assumptions_andSize.log" Print Assumptions RLI434Sq_andSize.
Redirect "squashify_assumptions_trueSize.log" Print Assumptions RLI434Sq_trueSize.
Redirect "squashify_assumptions_falseSize.log" Print Assumptions RLI434Sq_falseSize.
