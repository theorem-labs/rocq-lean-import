From LeanImport Require Import Lean.

(* Rocq's kernel refuses a match of a squashed type into a type that is not in SProp (README, "Subsingletons").
   T and Binder of dumps/lean434/squash.ndjson (see tests/squashify.v) are squashed by Lean's kernel: each has a
   field whose type is K T (or Nat -> K Binder), K : Prop -> Type, so a match of T into K T is a large elimination
   that Lean forbids, and Rocq must forbid it too. BinderProp, whose field is in Prop, is not squashed: a match of
   it into Nat is the control, which is accepted. tests/squashify_match.expect checks the logs. *)
Set Lean Error Mode "Fail".
Lean Import "../dumps/lean434/squash.ndjson".

Redirect "squashify_match_T.log" Fail Definition RLI434Sq_pick (t : RLI434Sq_T) : RLI434Sq_K RLI434Sq_T :=
  match t with RLI434Sq_T_mk b => b end.

Redirect "squashify_match_Binder.log" Fail Definition RLI434Sq_pick_binder (t : RLI434Sq_Binder) :
  Nat -> RLI434Sq_K RLI434Sq_Binder :=
  match t with RLI434Sq_Binder_mk b => b end.

(* The control: a match into Nat of a type whose recursive field is in Prop. *)
Definition RLI434Sq_pick_prop (t : RLI434Sq_BinderProp) : Nat :=
  match t with RLI434Sq_BinderProp_mk b => Nat_zero end.
Redirect "squashify_match_control.log" Print Assumptions RLI434Sq_pick_prop.
