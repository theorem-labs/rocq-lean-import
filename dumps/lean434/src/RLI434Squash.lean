/- Fixture for tests/squashify.v and tests/squashify_match.v:
   - RLI434Sq.T: Prop with one constructor whose field has type RLI434Sq.K RLI434Sq.T, where
     RLI434Sq.K : Prop -> Type reduces to the two-constructor type RLI434Sq.Two. Lean's kernel
     accepts it and squashes it (elim_only_at_universe_zero: one constructor, field not in Prop
     and not a result argument; no exemption for a field mentioning the type).
   - RLI434Sq.Binder: Prop with one constructor whose field has type Nat -> RLI434Sq.K RLI434Sq.Binder
     (mentions the type under a binder, sort Type: Lean squashes it).
   - RLI434Sq.BinderProp: Prop with one constructor whose field has type Nat -> RLI434Sq.BinderProp
     (mentions the type under a binder, sort Prop: Lean lets it eliminate into any sort).
   - RLI434Sq.Forced: Nat -> Prop with one constructor whose non-Prop field n : Nat is an argument
     of the result type (Lean lets it eliminate into any sort).
   - RLI434Sq.BoxProp: Prop with one constructor whose non-Prop field is not a result argument
     (Lean squashes it).
   - RLI434Sq.TwoProp: Prop with two constructors (Lean squashes it).
   Exported alongside Lean's own Acc, Eq, And, True and False, and with one known-good proof that uses each
   one's recursor into Type (useEq, accSize, andSize, trueSize, falseSize), which Lean permits: a fix that
   squashed one of them would stop these from importing. -/
namespace RLI434Sq

inductive Two where
  | x : Two
  | y : Two

def K (_ : Prop) : Type := Two

inductive T : Prop where
  | mk : K T → T

inductive Binder : Prop where
  | mk : (Nat → K Binder) → Binder

inductive BinderProp : Prop where
  | mk : (Nat → BinderProp) → BinderProp

inductive Forced : Nat → Prop where
  | mk (n : Nat) : Forced n

inductive BoxProp : Prop where
  | mk (n : Nat) : BoxProp

inductive TwoProp : Prop where
  | a : TwoProp
  | b : TwoProp

noncomputable def useEq {α : Type} {a b : α} (h : a = b) (p : α → Type) (x : p a) : p b :=
  Eq.rec (motive := fun y _ => p y) x h

noncomputable def accSize {α : Type} {r : α → α → Prop} {a : α} (h : Acc r a) : Nat :=
  Acc.rec (motive := fun _ _ => Nat) (fun _ _ _ => 0) h

noncomputable def andSize {a b : Prop} (h : a ∧ b) : Nat :=
  And.rec (motive := fun _ => Nat) (fun _ _ => 0) h

noncomputable def trueSize (h : True) : Nat :=
  True.rec (motive := fun _ => Nat) 0 h

noncomputable def falseSize (h : False) : Nat :=
  False.rec (fun _ => Nat) h

end RLI434Sq
