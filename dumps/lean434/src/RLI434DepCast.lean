import Lean

/- BET-1525: a hole of a cast whose argument a later argument's declared type names (tests/litarith_depcast.v,
   README, "Transport of proof arguments across Nat literals"). Each theorem passes a proof `h` of `Q 65536 a` where
   `Q 65536 d` is expected. `a` and `d` differ at a pair of closed constants: `eK` in `a` and `cK` in `d`, where `cK` is
   defined as `eK`, so that Lean converts the two by one delta step and the pass casts the pair along a lemma
   `eK = cK` (both sides evaluate through a held product; a width `ewK`, `cwK` is a pair of closed Nat terms). In
   `ite c inst t e` and `dite c inst t e` the instance's declared type `Decidable c` names the condition `c`, and
   `dite`'s branches' types `c → α` and `¬c → α` name it too: a hole in `c` that the instance does not share leaves
   the motive's instance of the wrong type. The theorems after `dc_mixed` take the rules of dependent places one by
   one: each rule has a theorem whose holes agree (one cast) or disagree (no cast, and no value the kernel
   refuses); `dc_proj` takes a term whose type the pass does not read (a primitive projection). -/
namespace RLI434DC

axiom Q {α : Type} : Nat → α → Prop

def D : Int := 9 * 1000 * 1000

def e1 : Int := 8 * 1024 * 1024 + 1
def c1 : Int := e1
def e2 : Int := 8 * 1024 * 1024 + 2
def c2 : Int := e2
def e3 : Int := 8 * 1024 * 1024 + 3
def c3 : Int := e3
def e4 : Int := 8 * 1024 * 1024 + 4
def c4 : Int := e4
def f4 : Int := D
def e5 : Int := 8 * 1024 * 1024 + 5
def c5 : Int := e5
def ew : Nat := 4096 + 4096
def cw : Nat := ew
def e7 : Int := 8 * 1024 * 1024 + 7
def c7 : Int := e7
def e8 : Int := 8 * 1024 * 1024 + 8
def c8 : Int := e8
def g8 : Int := 8 * 1024 * 1024 + 80
def k8 : Int := g8
def e9 : Int := 8 * 1024 * 1024 + 9
def c9 : Int := e9
def en : Nat := 4096 * 4096 + 10
def cn : Nat := en
def e11 : Int := 8 * 1024 * 1024 + 11
def c11 : Int := e11
def c12 : Int := 8 * 1024 * 1024 + 12
def e13 : Int := 8 * 1024 * 1024 + 13
def c13 : Int := e13
def e14 : Int := 8 * 1024 * 1024 + 14
def c14 : Int := e14
-- a pair the kernel would compute on the unary Nat (2 ^ 23 against 8388608), as RLI434Open's l_pair
def big : Int := (2 : Int) ^ (23 : Nat)

-- a hole in an argument no later argument's type names: ite's branch, whose type is α
theorem dc_free (b : Bool) (h : Q 65536 (@ite Int (b = true) (instDecidableEqBool b true) e1 0)) :
    Q 65536 (@ite Int (b = true) (instDecidableEqBool b true) c1 0) := h

-- the condition alone: the instance, Lean's same term on both sides, is the condition's dependent twin and is kept
theorem dc_keep (h : Q 65536 (@ite Nat (e2 < D) (Int.decLt c2 D) 1 0)) :
    Q 65536 (@ite Nat (c2 < D) (Int.decLt c2 D) 1 0) := h

-- the condition and its twin at the same place (the instance names e3 too): one hole, a motive of the right type
theorem dc_same (h : Q 65536 (@ite Nat (e3 < D) (Int.decLt e3 D) 1 0)) :
    Q 65536 (@ite Nat (c3 < D) (Int.decLt c3 D) 1 0) := h

-- the twin differs at another place (f4 is D): a hole in the condition, another in the instance, neither shared
theorem dc_other (h : Q 65536 (@ite Nat (e4 < D) (Int.decLt c4 f4) 1 0)) :
    Q 65536 (@ite Nat (c4 < D) (Int.decLt c4 D) 1 0) := h

-- two later dependents of the condition, one kept: dite's instance (kept) and its branches (their binder types)
theorem dc_two (h : Q 65536 (@dite Nat (e5 < D) (Int.decLt c5 D) (fun _ => 1) (fun _ => 0))) :
    Q 65536 (@dite Nat (c5 < D) (Int.decLt c5 D) (fun _ => 1) (fun _ => 0)) := h

-- a BitVec width: Q's type argument BitVec ew and BitVec.ofNat's width, both places a hole of the one pair ew, cw
theorem dc_bv (h : Q 65536 (BitVec.ofNat ew 5)) : Q 65536 (BitVec.ofNat cw 5) := h

-- under a binder: the condition alone, in a lambda's body
theorem dc_binder (h : Q 65536 (fun y : Int => @ite Nat (e7 < y) (Int.decLt c7 y) 1 0)) :
    Q 65536 (fun y : Int => @ite Nat (c7 < y) (Int.decLt c7 y) 1 0) := h

-- nested: an outer ite whose condition and instance share their hole, around an inner ite whose condition alone has one
theorem dc_nest (h : Q 65536 (@ite Nat (e8 < D) (Int.decLt e8 D) (@ite Nat (g8 < D) (Int.decLt k8 D) 1 2) 0)) :
    Q 65536 (@ite Nat (c8 < D) (Int.decLt c8 D) (@ite Nat (k8 < D) (Int.decLt k8 D) 1 2) 0) := h

-- a dite whose instance shares the hole: the condition, the instance and both binder types at one hole
theorem dc_dsame (h : Q 65536 (@dite Nat (e9 < D) (Int.decLt e9 D) (fun _ => 1) (fun _ => 0))) :
    Q 65536 (@dite Nat (c9 < D) (Int.decLt c9 D) (fun _ => 1) (fun _ => 0)) := h

-- a Nat comparison (Nat.decLt), the condition alone
theorem dc_nat (h : Q 65536 (@ite Nat (en < 20000000) (Nat.decLt cn 20000000) 1 0)) :
    Q 65536 (@ite Nat (cn < 20000000) (Nat.decLt cn 20000000) 1 0) := h

-- a Bool comparison (Int's ==, instDecidableEqBool), the condition alone
theorem dc_bool (h : Q 65536 (@ite Nat ((e11 == D) = true) (instDecidableEqBool (c11 == D) true) 1 0)) :
    Q 65536 (@ite Nat ((c11 == D) = true) (instDecidableEqBool (c11 == D) true) 1 0) := h

-- no hole: the two types are the same term
theorem dc_none (h : Q 65536 (@ite Nat (c12 < D) (Int.decLt c12 D) 1 0)) :
    Q 65536 (@ite Nat (c12 < D) (Int.decLt c12 D) 1 0) := h

-- two arguments: the condition alone in the first; in the second, big against 8388608, which the kernel computes on the
-- unary Nat without its cast (Lean's value outlasts the entry's limit)
theorem dc_pair (h1 : Q 65536 (@ite Nat (e13 < D) (Int.decLt c13 D) 1 0)) (h2 : Q 65536 big) :
    Q 65536 (@ite Nat (c13 < D) (Int.decLt c13 D) 1 0) ∧ Q 65536 (8388608 : Int) := ⟨h1, h2⟩

-- one argument with both: the condition alone, and big against 8388608 in a branch
theorem dc_mixed (h : Q 65536 (@ite Int (e14 < D) (Int.decLt c14 D) big 0)) :
    Q 65536 (@ite Int (c14 < D) (Int.decLt c14 D) (8388608 : Int) 0) := h

-- Heads whose declared types name an earlier argument in a later one: `W`'s second argument is an instance for each
-- value of its first, `G`'s and `R`'s second arguments have types over their first, `U`'s third is an instance over
-- its first two, and the type of `TP`'s second parameter names its first.
axiom W (p : Int → Prop) (d : (y : Int) → Decidable (p y)) : Prop
axiom G (n : Nat) (v : BitVec n) : Nat
axiom R (n : Nat) (f : BitVec n → Nat) : Prop
axiom U (a b : Int) (d : Decidable (a < b)) : Prop
inductive TP (n : Nat) (v : BitVec n) : Prop where
  | mk : TP n v

def e15 : Int := 8 * 1024 * 1024 + 15
def c15 : Int := e15
def en16 : Nat := 4096 * 4096 + 16
def cn16 : Nat := en16
def e17 : Int := 8 * 1024 * 1024 + 17
def c17 : Int := e17
def g17 : Int := 8 * 1024 * 1024 + 170
def k17 : Int := g17
def ew18 : Nat := 4096 + 4096 + 18
def cw18 : Nat := ew18
def ew19 : Nat := 4096 + 4096 + 19
def cw19 : Nat := ew19
def ew20 : Nat := 4096 + 4096 + 20
def cw20 : Nat := ew20
def ew21 : Nat := 4096 + 4096 + 21
def cw21 : Nat := ew21
def ew22 : Nat := 4096 + 4096 + 22
def cw22 : Nat := ew22
def ew23 : Nat := 4096 + 4096 + 23
def cw23 : Nat := ew23
def ew24 : Nat := 4096 + 4096 + 24
def cw24 : Nat := ew24
def e25 : Int := 8 * 1024 * 1024 + 25
def c25 : Int := e25
def e26 : Int := 8 * 1024 * 1024 + 26
def c26 : Int := e26
def g26 : Int := 8 * 1024 * 1024 + 260
def k26 : Int := g26
def e27 : Int := 8 * 1024 * 1024 + 27
def c27 : Int := e27
def e28 : Int := 8 * 1024 * 1024 + 28
def c28 : Int := e28
def g28 : Int := 8 * 1024 * 1024 + 280
def k28 : Int := g28
def e29 : Int := 8 * 1024 * 1024 + 29
def c29 : Int := e29
def ew30 : Nat := 4096 + 4096 + 30
def cw30 : Nat := ew30
def ew31 : Nat := 4096 + 4096 + 31
def cw31 : Nat := ew31
def e32 : Int := 8 * 1024 * 1024 + 32
def c32 : Int := e32
def g32 : Int := 8 * 1024 * 1024 + 320
def k32 : Int := g32
def ew33 : Nat := 4096 + 4096 + 33
def cw33 : Nat := ew33
def ew34 : Nat := 4096 + 4096 + 34
def cw34 : Nat := ew34
def ew35 : Nat := 4096 + 4096 + 35
def cw35 : Nat := ew35
def ew36 : Nat := 4096 + 4096 + 36
def cw36 : Nat := ew36

-- a twin whose declared type is a definition (instDecidableEqBool : DecidableEq Bool), at the same place as the
-- condition: its products are read through DecidableEq
theorem dc_beq (h : Q 65536 (@ite Nat ((e15 == D) = true) (instDecidableEqBool (e15 == D) true) 1 0)) :
    Q 65536 (@ite Nat ((c15 == D) = true) (instDecidableEqBool (c15 == D) true) 1 0) := h

-- the same of instDecidableEqNat : DecidableEq Nat
theorem dc_neq (h : Q 65536 (@ite Nat (en16 = 20000000) (instDecidableEqNat en16 20000000) 1 0)) :
    Q 65536 (@ite Nat (cn16 = 20000000) (instDecidableEqNat cn16 20000000) 1 0) := h

-- such a twin that differs at another place (g17 against k17): neither hole is shared
theorem dc_beqx (h : Q 65536 (@ite Nat ((e17 == k17) = true) (instDecidableEqBool (c17 == g17) true) 1 0)) :
    Q 65536 (@ite Nat ((c17 == k17) = true) (instDecidableEqBool (c17 == k17) true) 1 0) := h

-- a bound variable: x's declared type holds the hole that Q's type argument holds
theorem dc_var (h : @Q Prop 65536 (∀ x : BitVec ew18, @Q (BitVec ew18) 65536 x)) :
    @Q Prop 65536 (∀ x : BitVec cw18, @Q (BitVec cw18) 65536 x) := h

-- a bound variable whose declared type alone holds the hole
theorem dc_varx (h : @Q Prop 65536 (∀ x : BitVec ew19, @Q (BitVec cw19) 65536 x)) :
    @Q Prop 65536 (∀ x : BitVec cw19, @Q (BitVec cw19) 65536 x) := h

-- a bound variable as a head: f's declared type names its first argument in its second's type; the first alone
-- holds the hole
theorem dc_head (h : @Q Prop 65536 (∀ f : (n : Nat) → BitVec n → Prop, f ew20 (BitVec.ofNat cw20 5))) :
    @Q Prop 65536 (∀ f : (n : Nat) → BitVec n → Prop, f cw20 (BitVec.ofNat cw20 5)) := h

-- the same head, both arguments at the hole
theorem dc_heads (h : @Q Prop 65536 (∀ f : (n : Nat) → BitVec n → Prop, f ew21 (BitVec.ofNat ew21 5))) :
    @Q Prop 65536 (∀ f : (n : Nat) → BitVec n → Prop, f cw21 (BitVec.ofNat cw21 5)) := h

-- a variable of the entry as a head, the first argument alone at the hole
theorem dc_outer (f : (n : Nat) → BitVec n → Prop) (h : @Q Prop 65536 (f ew22 (BitVec.ofNat cw22 5))) :
    @Q Prop 65536 (f cw22 (BitVec.ofNat cw22 5)) := h

-- a bound variable as a head whose own declared type holds the hole in its domain, as its argument's type does
theorem dc_fdom (h : @Q Prop 65536 (∀ (f : BitVec ew23 → Prop) (y : BitVec ew23), f y)) :
    @Q Prop 65536 (∀ (f : BitVec cw23 → Prop) (y : BitVec cw23), f y) := h

-- such a head whose argument's type does not hold the hole
theorem dc_fdomx (h : @Q Prop 65536 (∀ (f : BitVec ew24 → Prop) (y : BitVec cw24), f y)) :
    @Q Prop 65536 (∀ (f : BitVec cw24 → Prop) (y : BitVec cw24), f y) := h

-- a lambda whose body's type holds the hole that W's first argument holds
theorem dc_lam (h : @Q Prop 65536 (W (fun y => e25 < y) (fun y => Int.decLt e25 y))) :
    @Q Prop 65536 (W (fun y => c25 < y) (fun y => Int.decLt c25 y)) := h

-- a lambda whose body's type holds another hole (g26 against k26)
theorem dc_lamx (h : @Q Prop 65536 (W (fun y => e26 < y + k26) (fun y => Int.decLt c26 (y + g26)))) :
    @Q Prop 65536 (W (fun y => c26 < y + k26) (fun y => Int.decLt c26 (y + k26))) := h

-- a let whose body's type holds the condition's hole
theorem dc_letb (h : Q 65536 (@ite Nat (e27 < D) (let _u : Nat := 0; Int.decLt e27 D) 1 0)) :
    Q 65536 (@ite Nat (c27 < D) (let _u : Nat := 0; Int.decLt c27 D) 1 0) := h

-- a let whose body's type holds another hole (g28 against k28)
theorem dc_letbx (h : Q 65536 (@ite Nat (e28 < k28) (let _u : Nat := 0; Int.decLt c28 g28) 1 0)) :
    Q 65536 (@ite Nat (c28 < k28) (let _u : Nat := 0; Int.decLt c28 k28) 1 0) := h

-- a let's value at the hole: the condition names the let's variable, the instance the pair itself
theorem dc_letv (h : Q 65536 (let x : Int := e29; @ite Nat (x < D) (Int.decLt e29 D) 1 0)) :
    Q 65536 (let x : Int := c29; @ite Nat (x < D) (Int.decLt c29 D) 1 0) := h

-- a let's declared type at the hole (and the type argument of its body's equation), its value's type not
theorem dc_letd (h : @Q Prop 65536 (let x : BitVec ew30 := BitVec.ofNat cw30 5; x = x)) :
    @Q Prop 65536 (let x : BitVec cw30 := BitVec.ofNat cw30 5; x = x) := h

-- a partial application: G ew31 : BitVec ew31 → Nat, whose product's domain names G's first argument
theorem dc_part (h : @Q Prop 65536 (R ew31 (G ew31))) : @Q Prop 65536 (R cw31 (G cw31)) := h

-- two earlier arguments, each at a hole of its own, both named by the third's declared type
theorem dc_union (h : @Q Prop 65536 (U e32 g32 (Int.decLt e32 g32))) :
    @Q Prop 65536 (U c32 k32 (Int.decLt c32 k32)) := h

-- a constructor as a head: Sigma.mk's second field's type names its first; the first alone holds the hole
theorem dc_ctor (h : @Q (@Sigma Nat BitVec) 65536 (@Sigma.mk Nat BitVec ew33 (BitVec.ofNat cw33 5))) :
    @Q (@Sigma Nat BitVec) 65536 (@Sigma.mk Nat BitVec cw33 (BitVec.ofNat cw33 5)) := h

-- an inductive type as a head: TP's second parameter's type names its first; the first alone holds the hole
theorem dc_ind (h : @Q Prop 65536 (TP ew34 (BitVec.ofNat cw34 5))) :
    @Q Prop 65536 (TP cw34 (BitVec.ofNat cw34 5)) := h

-- id's result type is its type argument. The application-specific retry exposes its extra product; both the
-- type argument of Q and the result of id g name the same width hole.
theorem dc_more (g : (n : Nat) → BitVec n) (h : @Q (BitVec ew35) 65536 (@id ((n : Nat) → BitVec n) g ew35)) :
    @Q (BitVec cw35) 65536 (@id ((n : Nat) → BitVec n) g cw35) := h

-- Same retry, but Q's type argument does not share the width hole. Drop it rather than build a refused motive.
theorem dc_morex (g : (n : Nat) → BitVec n) (h : @Q (BitVec cw36) 65536 (@id ((n : Nat) → BitVec n) g ew36)) :
    @Q (BitVec cw36) 65536 (@id ((n : Nat) → BitVec n) g cw36) := h

def ew37 : Nat := 4096 + 4096 + 37
def cw37 : Nat := ew37
def ew38 : Nat := 4096 + 4096 + 38
def cw38 : Nat := ew38
def ew39 : Nat := 4096 + 4096 + 39
def cw39 : Nat := ew39
def ew40 : Nat := 4096 + 4096 + 40
def cw40 : Nat := ew40
def ew41 : Nat := 4096 + 4096 + 41
def cw41 : Nat := ew41
def ew42 : Nat := 4096 + 4096 + 42
def cw42 : Nat := ew42
def ew43 : Nat := 4096 + 4096 + 43
def cw43 : Nat := ew43

structure CastBox (n : Nat) where
  val : BitVec n

def castPack (n : Nat) (v : BitVec n) : CastBox n := ⟨v⟩

-- Emit Expr.proj itself, not an application of the projection constant.
open Lean Elab Term in
elab "dcField% " t:term : term => do
  let e ← elabTerm t none
  return .proj ``CastBox 0 e

-- The type of a primitive projection is unread. The width really is shared, so the kernel accepts the cast.
theorem dc_proj (h : @Q Prop 65536 (∀ r : CastBox ew37, @Q (BitVec ew37) 65536 (dcField% r))) :
    @Q Prop 65536 (∀ r : CastBox cw37, @Q (BitVec cw37) 65536 (dcField% r)) := h

-- The projection's subject contains a dependent application. Its first argument alone carries the hole.
theorem dc_pwalk (v : BitVec cw38) (h : @Q (BitVec cw38) 65536 (dcField% (castPack ew38 v))) :
    @Q (BitVec cw38) 65536 (dcField% (castPack cw38 v)) := h

-- A Lean match is an application with an explicit motive, not a raw Rocq Case. Its result shares Q's width.
theorem dc_match (b : Bool) (g : (n : Nat) → BitVec n)
    (h : @Q (BitVec ew39) 65536 (@Bool.casesOn (fun _ => BitVec ew39) b (g ew39) (g ew39))) :
    @Q (BitVec cw39) 65536 (@Bool.casesOn (fun _ => BitVec cw39) b (g cw39) (g cw39)) := h

-- The match branch uses a variable whose binder alone carries a hole. The branch passes it to a fixed width.
theorem dc_mbody (b : Bool)
    (h : @Q Prop 65536 (∀ x : BitVec ew40, @Bool.casesOn (fun _ => Prop) b True (@Q (BitVec cw40) 65536 x))) :
    @Q Prop 65536 (∀ x : BitVec cw40, @Bool.casesOn (fun _ => Prop) b True (@Q (BitVec cw40) 65536 x)) := h

-- The type comparison beta-normalizes the redex before the dependency walk.
theorem dc_redex (x : BitVec cw41)
    (h : @Q Prop 65536 ((fun n : Nat => fun y : BitVec n => @Q (BitVec n) 65536 y) ew41 x)) :
    @Q Prop 65536 ((fun n : Nat => fun y : BitVec n => @Q (BitVec n) 65536 y) cw41 x) := h

-- Partial application of a bound head: the remaining product's domain carries the hole in the declared type.
theorem dc_bpart (h : @Q Prop 65536 (∀ f : Nat → BitVec ew42 → Nat, R ew42 (f 0))) :
    @Q Prop 65536 (∀ f : Nat → BitVec cw42 → Nat, R cw42 (f 0)) := h

-- Although T's occurrence is Keep, its let value carries the width hole. Do not substitute T to expose a product.
theorem dc_letparam
    (h : @Q Prop 65536 (∀ g : Unit → BitVec ew43,
      let T := Unit → BitVec ew43
      @Q (BitVec ew43) 65536 (@id T g ()))) :
    @Q Prop 65536 (∀ g : Unit → BitVec cw43,
      let T := Unit → BitVec cw43
      @Q (BitVec cw43) 65536 (@id T g ())) := h

end RLI434DC
