/- Fixture for the recursor read of the importer (tests/squashify_decide.v).

   Lean v4.34.0's kernel decides each type's elimination by [elim_only_at_universe_zero]; its recursor holds the
   decision: a motive in [Sort u] for a universe parameter [u] of the recursor's own (a recursor with one universe
   parameter more than its type), or in [Prop] (no such parameter). The elaborator refuses a type whose resulting
   universe may be [Prop] for some parameter values, and generates auxiliary declarations that do not exist for
   them, so the four types of [Sort u] are added to the environment by [addDecl] (as the declarations of an
   elaborated inductive type are): Lean's kernel checks them.

   - SortU: Sort u, two constructors: Prop-only (u can be 0).
   - SortU0: Sort u, no constructor: any sort.
   - SortUProp: Sort u, one constructor whose field is a proof: any sort.
   - SortUNonProp: Sort u, one constructor whose field is in Sort u and is no argument of the result type: Prop-only.
   - PlantedAny, PlantedSucc, NoRec: Prop, two constructors: Prop-only. PlantedProp, PlantedMotive: Prop, one
     constructor, no field: any sort. Each has a type of its own, so that the test imports them one after the
     other. Their exports are edited where the test plants a disagreement between the export's recursor and the
     rule, or leaves out the recursor (the edits are in the README of dumps/lean434). -/
import Lean
open Lean Elab Command

namespace RLI434Sq

inductive PlantedAny : Prop where
  | a : PlantedAny
  | b : PlantedAny

inductive PlantedSucc : Prop where
  | a : PlantedSucc
  | b : PlantedSucc

inductive NoRec : Prop where
  | a : NoRec
  | b : NoRec

inductive PlantedProp : Prop where
  | mk : PlantedProp

inductive PlantedMotive : Prop where
  | mk : PlantedMotive

end RLI434Sq

private def addSortInd (name : Name) (nparams : Nat) (type : Expr) (ctors : List (Name × Expr)) : CommandElabM Unit := do
  let d := Declaration.inductDecl [`u] nparams
    [{ name, type, ctors := ctors.map fun (n, t) => { name := n, type := t } }] false
  liftCoreM <| addDecl d

elab "addSortInds" : command => do
  let u := mkLevelParam `u
  let sortU := mkSort u
  let prop := mkSort Level.zero
  let c (n : Name) := mkConst n [u]
  addSortInd `RLI434Sq.SortU 0 sortU
    [(`RLI434Sq.SortU.a, c `RLI434Sq.SortU), (`RLI434Sq.SortU.b, c `RLI434Sq.SortU)]
  addSortInd `RLI434Sq.SortU0 0 sortU []
  addSortInd `RLI434Sq.SortUProp 1 (mkForall `p .default prop sortU)
    [(`RLI434Sq.SortUProp.mk,
      mkForall `p .default prop (mkForall `h .default (mkBVar 0) (mkApp (c `RLI434Sq.SortUProp) (mkBVar 1))))]
  addSortInd `RLI434Sq.SortUNonProp 1 (mkForall `α .default sortU sortU)
    [(`RLI434Sq.SortUNonProp.mk,
      mkForall `α .default sortU (mkForall `x .default (mkBVar 0) (mkApp (c `RLI434Sq.SortUNonProp) (mkBVar 1))))]

addSortInds

#check @RLI434Sq.SortU.rec
#check @RLI434Sq.SortU0.rec
#check @RLI434Sq.SortUProp.rec
#check @RLI434Sq.SortUNonProp.rec
#check @RLI434Sq.PlantedAny.rec
#check @RLI434Sq.PlantedSucc.rec
#check @RLI434Sq.NoRec.rec
#check @RLI434Sq.PlantedProp.rec
#check @RLI434Sq.PlantedMotive.rec
