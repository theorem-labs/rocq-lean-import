import Init

/- Fixtures for same-constructor equality refutation at parameterless data types
   (one_arg_proj and refute_prop's refute_data).
   Each theorem passes a proof of `Q 65536 a` (or `Q2 65536 a1 a2`) where `Q 65536 d`
   (or `Q2 65536 d1 d2`) is expected; `Q` and `Q2` are axioms, so the literal 65536
   passes the transport gate and each pair is evaluated by literal arithmetic. -/
namespace RLI434Mixed

axiom Q {α : Type} : Nat → α → Prop
axiom Q2 {α β : Type} : Nat → α → β → Prop

-- Witness type: parameterless, no indices, every constructor has arity 1,
-- but only constructor `a` takes `Nat`; constructor `b` takes `Bool`.
inductive Mixed where
  | a (n : Nat)
  | b (x : Bool)

def Mixed.natVal : Mixed → Nat
  | .a n => n
  | .b _ => 0

def Mixed.boolVal : Mixed → Bool
  | .a _ => false
  | .b x => x

def Mixed.isB : Mixed → Bool
  | .a _ => false
  | .b _ => true

def Mixed.decEq : (x y : Mixed) → Decidable (x = y)
  | .a n, .a m =>
    match Nat.decEq n m with
    | isTrue h => isTrue (congrArg Mixed.a h)
    | isFalse h => isFalse (fun e => h (congrArg Mixed.natVal e))
  | .b x, .b y =>
    match Bool.decEq x y with
    | isTrue h => isTrue (congrArg Mixed.b h)
    | isFalse h => isFalse (fun e => h (congrArg Mixed.boolVal e))
  | .a _, .b _ => isFalse (fun e => Bool.noConfusion (congrArg Mixed.isB e))
  | .b _, .a _ => isFalse (fun e => Bool.noConfusion (congrArg Mixed.isB e))

instance : DecidableEq Mixed := Mixed.decEq

def dec_mixed (x y : Mixed) : Nat := if x = y then 65536 - 31 else 65536 - 30

-- Same-constructor false equation on `Mixed` via `decision_value` (held `if`):
-- One large operand suffices to hold the inner Nat.beq, as in the Int fixture.
theorem mixed_if (h : Q 65536 (dec_mixed (Mixed.a 65536) (Mixed.a 3))) : Q 65536 65506 := h

-- Control theorem (decision_value path): a second literal-arithmetic site (`70000 - 31` vs `69969`)
-- in the same argument makes an argument left wholly uncast by a refused lemma visible.
theorem mixed_control
    (h : Q2 65536 (dec_mixed (Mixed.a 65537) (Mixed.a 4)) (70000 - 31 : Nat)) :
    Q2 65536 65506 69969 := h

-- Same-constructor false equation on `Mixed` via `held_value` (held `decide` of value false).
theorem mixed_decide (h : Q 65536 (decide (Mixed.a 65536 = Mixed.a 65537))) : Q 65536 false := h

-- Control theorem (held_value path): a second literal-arithmetic site (`70001 - 31` vs `69970`)
-- in the same argument alongside a held `decide` of value false on `Mixed`.
theorem mixed_decide_control
    (h : Q2 65536 (decide (Mixed.a 65538 = Mixed.a 5)) (70001 - 31 : Nat)) :
    Q2 65536 false 69970 := h

-- Positive controls on `Mixed`: different constructors (refuted by `ctor_absurd`) and equal values
-- (proved by `prove_eq_values`), neither of which uses `one_arg_proj`.
theorem mixed_diff_ctor (h : Q 65536 (decide (Mixed.a 65536 = Mixed.b true))) : Q 65536 false := h
theorem mixed_eq_true (h : Q 65536 (dec_mixed (Mixed.a 65536) (Mixed.a 65536))) : Q 65536 65505 := h

-- Positive case: a parameterless, indexless inductive type (not Lean's `Int`) whose every
-- constructor takes exactly one `Nat` argument; same-constructor refutation must still cast.
inductive AllNat where
  | p (n : Nat)
  | q (n : Nat)
  | r (n : Nat)

def AllNat.val : AllNat → Nat
  | .p n => n
  | .q n => n
  | .r n => n

def AllNat.isP : AllNat → Bool
  | .p _ => true
  | .q _ => false
  | .r _ => false

def AllNat.isQ : AllNat → Bool
  | .p _ => false
  | .q _ => true
  | .r _ => false

def AllNat.decEq : (x y : AllNat) → Decidable (x = y)
  | .p n, .p m =>
    match Nat.decEq n m with
    | isTrue h => isTrue (congrArg AllNat.p h)
    | isFalse h => isFalse (fun e => h (congrArg AllNat.val e))
  | .q n, .q m =>
    match Nat.decEq n m with
    | isTrue h => isTrue (congrArg AllNat.q h)
    | isFalse h => isFalse (fun e => h (congrArg AllNat.val e))
  | .r n, .r m =>
    match Nat.decEq n m with
    | isTrue h => isTrue (congrArg AllNat.r h)
    | isFalse h => isFalse (fun e => h (congrArg AllNat.val e))
  | .p _, .q _ => isFalse (fun e => Bool.noConfusion (congrArg AllNat.isP e))
  | .p _, .r _ => isFalse (fun e => Bool.noConfusion (congrArg AllNat.isP e))
  | .q _, .p _ => isFalse (fun e => Bool.noConfusion (congrArg AllNat.isP e))
  | .q _, .r _ => isFalse (fun e => Bool.noConfusion (congrArg AllNat.isQ e))
  | .r _, .p _ => isFalse (fun e => Bool.noConfusion (congrArg AllNat.isP e))
  | .r _, .q _ => isFalse (fun e => Bool.noConfusion (congrArg AllNat.isQ e))

instance : DecidableEq AllNat := AllNat.decEq

def dec_allnat (x y : AllNat) : Nat := if x = y then 65536 - 31 else 65536 - 30

theorem allnat_if (h : Q 65536 (dec_allnat (AllNat.p 65536) (AllNat.p 3))) : Q 65536 65506 := h
theorem allnat_decide (h : Q 65536 (decide (AllNat.q 65536 = AllNat.q 3))) : Q 65536 false := h

-- Indexed inductive type whose constructors each take one `Nat` argument.
-- Because `Idx 0` is an application (`App`), `refute_data` declines it before the `Ind` arm,
-- while the guard also enforces zero indices (`mind_nrealdecls = 0`).
inductive Idx : Nat → Type where
  | a (n : Nat) : Idx 0
  | b (n : Nat) : Idx 0

def Idx.val : (k : Nat) → Idx k → Nat
  | _, .a n => n
  | _, .b n => n

def Idx.isB : (k : Nat) → Idx k → Bool
  | _, .a _ => false
  | _, .b _ => true

def Idx.decEq : {k : Nat} → (x y : Idx k) → Decidable (x = y)
  | _, .a n, .a m =>
    match Nat.decEq n m with
    | isTrue h => isTrue (congrArg Idx.a h)
    | isFalse h => isFalse (fun e => h (congrArg (Idx.val 0) e))
  | _, .b n, .b m =>
    match Nat.decEq n m with
    | isTrue h => isTrue (congrArg Idx.b h)
    | isFalse h => isFalse (fun e => h (congrArg (Idx.val 0) e))
  | _, .a _, .b _ => isFalse (fun e => Bool.noConfusion (congrArg (Idx.isB 0) e))
  | _, .b _, .a _ => isFalse (fun e => Bool.noConfusion (congrArg (Idx.isB 0) e))

instance {k : Nat} : DecidableEq (Idx k) := Idx.decEq

def dec_idx (x y : Idx 0) : Nat := if x = y then 65536 - 31 else 65536 - 30

theorem idx_if (h : Q 65536 (dec_idx (Idx.a 65536) (Idx.a 3))) : Q 65536 65506 := h

end RLI434Mixed
