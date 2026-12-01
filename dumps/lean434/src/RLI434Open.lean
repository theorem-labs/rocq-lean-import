import Init

/- BET-1525 G-open: fixtures of literal arithmetic's open places (tests/litarith_open.v, README, "Transport of proof
   arguments across Nat literals"). Each theorem passes a proof of `Q 65536 a` where `Q 65536 d` is expected; `a`
   and `d` differ at an open place: two terms of different shapes, one or both holding a variable, whose closed
   sub-terms hold Int, Nat or omega arithmetic that Rocq's kernel computes on the unary `Nat`. The helpers `ip`,
   `ip3`, `np`, ... return their last argument, so that the kernel converts the two sides at once when each closed
   sub-term is at its value; `Q` is an axiom, so that the expected type holds the pair and the literal 65536 (the
   argument's gate). -/
namespace RLI434O

open Lean.Omega

axiom Q {α : Type} : Nat → α → Prop
axiom axB : Bool

def ip (_ y : Int) : Int := y
def ip3 (_ _ y : Int) : Int := y
def np (_ m : Nat) : Nat := m
def np3 (_ _ m : Nat) : Nat := m
def lp (_ : Int) (l : LinearCombo) : LinearCombo := l
def lp3 (_ _ : Int) (l : LinearCombo) : LinearCombo := l
def cp (_ : Int) (c : Coeffs) : Coeffs := c
def cp3 (_ _ : Int) (c : Coeffs) : Coeffs := c
def kp (_ : Int) (c : Constraint) : Constraint := c
def kp3 (_ _ : Int) (c : Constraint) : Constraint := c

-- a record whose second field's type mentions the first: the first is a dependent position
structure DP where
  n : Int
  e : n = n

def dp (_ : Int) (d : DP) : DP := d
def dp3 (_ _ : Int) (d : DP) : DP := d

-- the planted remainder of litarith_open_planted.ndjson (its value there: zero2's, which comes first in the export)
def zero2 (_ _ : Nat) : Nat := 0
def pmod (x y : Nat) : Nat := x % y

-- the shape of a corpus entry: a closed Int product against omega's evaluation of a linear combination
theorem o_big (x : Int) (h : Q 65536 (((8 : Int) * 1024) * 1024)) :
    Q 65536 (LinearCombo.eval (LinearCombo.mk 8388608 []) (Coeffs.ofList [x])) := h

-- the side that holds the variable: the expected type's, the argument type's, both
theorem o_right (x : Int) (h : Q 65536 ((100 : Int) * 1000)) : Q 65536 (ip x 100000) := h
theorem o_left (x : Int) (h : Q 65536 (ip x 100000)) : Q 65536 ((100 : Int) * 1000) := h
theorem o_both (x : Int) (h : Q 65536 (ip x (100 * 1000))) : Q 65536 (ip3 x x (200 * 500)) := h

-- the type of the sub-term: Nat, omega's LinearCombo, Coeffs and Constraint
theorem o_nat (n : Nat) (h : Q 65536 (np n (300 * 1000))) : Q 65536 (np3 n n 300000) := h
theorem o_lc (x : Int) (h : Q 65536 (lp x (LinearCombo.mk 100000 [] - LinearCombo.mk 1 [1]))) :
    Q 65536 (lp3 x x (LinearCombo.mk 99999 [-1])) := h
theorem o_coeffs (x : Int) (h : Q 65536 (cp x (Coeffs.ofList [100 * 1000]))) :
    Q 65536 (cp3 x x (Coeffs.ofList [100000])) := h
theorem o_cons (x : Int) (h : Q 65536 (kp x (Constraint.mk (some (100 * 1000)) none))) :
    Q 65536 (kp3 x x (Constraint.mk (some 100000) none)) := h

-- one sub-term, several, one at two places of a side, one on both sides; a side with none
theorem o_several (x : Int) (h : Q 65536 (ip3 x (100 * 1000) (300 * 1000))) : Q 65536 (ip x 300000) := h
theorem o_shared (x : Int) (h : Q 65536 (ip3 x (100 * 1000) (100 * 1000))) : Q 65536 (ip x 100000) := h
theorem o_sides (x : Int) (h : Q 65536 (ip x (100 * 1000))) : Q 65536 (ip3 x (100 * 1000) 100000) := h
theorem o_none (x : Int) (h : Q 65536 (ip x 100000)) : Q 65536 (ip3 x x 100000) := h

-- under a binder: a sub-term that mentions the bound variable (not closed), one that does not
theorem o_bound (h : Q 65536 (fun y : Int => ip y (y * 1000))) : Q 65536 (fun y : Int => ip3 y y (y * 1000)) := h
theorem o_unbound (h : Q 65536 (fun y : Int => ip y (100 * 1000))) : Q 65536 (fun y : Int => ip3 y y 100000) := h

-- evaluations that give no lemma: nothing held (every value below 65536), a stop before anything is held (a match
-- on an axiom), a held operation under Nat.beq (Nat.decEq)
theorem o_nothing (x : Int) (h : Q 65536 (ip x (2 * 3))) : Q 65536 (ip3 x x 6) := h
theorem o_stuck (x : Int) (h : Q 65536 (ip x (100 * 1000 + cond axB 1 2))) :
    Q 65536 (ip3 x x (100000 + cond axB 1 2)) := h
theorem o_no (n : Nat) (h : Q 65536 (np n (if (300 * 1000 : Nat) = 0 then 1 else 2))) : Q 65536 (np3 n n 2) := h

-- a dependent position: DP.mk's first argument, which the type of its second (the variable e) mentions
theorem o_dep (x : Int) (e : (100 : Int) * 1000 = 100 * 1000) (h : Q 65536 (dp x (DP.mk (100 * 1000) e))) :
    Q 65536 (dp3 x x (DP.mk 100000 e)) := h

-- a data definition (its type is no proposition): the same place as o_right inside PLift.up
def o_data (x : Int) (h : Q 65536 ((100 : Int) * 1000)) : PLift (Q 65536 (ip x 100000)) := ⟨h⟩

-- the planted remainder (litarith_open_planted.ndjson): on the argument's side a sub-term, then one whose value the
-- kernel refuses there; both are arguments np3 drops, so that the kernel never computes them (Lean's Nat.mod is
-- well-founded recursion, which Rocq's kernel unfolds very slowly)
theorem o_refused (n : Nat) (h : Q 65536 (np3 (300 * 1000) (pmod 70000 69999) n)) : Q 65536 (np n n) := h

-- the limits: o_cap_r is o_right with a product of its own (its lemma is declared in each limit row, not read from
-- the cache), o_cap_s a copy of o_several; one per cap or budget row of tests/litarith_open.v
theorem o_cap_r (x : Int) (h : Q 65536 ((101 : Int) * 1000)) : Q 65536 (ip x 101000) := h
theorem o_cap_s (x : Int) (h : Q 65536 (ip3 x (100 * 1000) (300 * 1000))) : Q 65536 (ip x 300000) := h

-- the enclosing nest (nat_diff's open_place below an Ended closed pair): nf and ng have one body, so that the closed
-- pair nf (fun y => ip y (100 * 1000)) against ng (fun y => ip3 y y 100000) is evaluated and stops at cond axB (no
-- lemma: Ended, a nest), and the bodies of its two lambdas are an open place inside that nest
noncomputable def nf (f : Int → Int) : Int := f 0 + cond axB 0 0
noncomputable def ng (f : Int → Int) : Int := f 0 + cond axB 0 0
theorem o_nest (h : Q 65536 (nf (fun y => ip y (100 * 1000)))) : Q 65536 (ng (fun y => ip3 y y 100000)) := h

-- Both lambda bodies share the enclosing pair's cap. The second place can
-- evaluate its product only after paying for the first place and its rule.
noncomputable def n2f (f g : Int → Int) : Int := f 0 + (g 0 + cond axB 0 0)
noncomputable def n2g (f g : Int → Int) : Int := f 0 + (g 0 + cond axB 0 0)
theorem o_nest_two (h : Q 65536 (n2f (fun y => ip y (100 * 1000)) (fun y => ip y (300 * 1000)))) :
    Q 65536 (n2g (fun y => ip3 y y 100000) (fun y => ip3 y y 300000)) := h

-- mutant g4's row: a closed sub-term with an operation inside a proof argument (qp's second, a proof of True): the
-- search does not go into it, so the place has no candidate and no cast; a search that went into proof arguments
-- would cast 100 * 1000 inside pf's argument
theorem pf (_ : Int) : True := trivial
def qp (_ : Int) (_ : True) : Int := 0
def qp3 (_ _ : Int) (_ : True) : Int := 0
theorem o_prf (x : Int) (h : Q 65536 (qp x (pf (100 * 1000)))) : Q 65536 (qp3 x x (pf 100000)) := h

-- mutant g7's row: o_big turned around, the closed product on the expected type's side; its hole's lemma
-- 8388608 = (8 * 1024) * 1024 needs eq_sym's proof, since the kernel cannot convert the other direction without
-- computing the product on the unary Nat (it overflows the stack, as for o_big at the head)
theorem o_bigl (x : Int) (h : Q 65536 (LinearCombo.eval (LinearCombo.mk 8388608 []) (Coeffs.ofList [x]))) :
    Q 65536 (((8 : Int) * 1024) * 1024) := h

-- review rows (revision 2). R11 on the expected type's side: np3 and np3b have different heads (so Lean unfolds them
-- without reducing pmod) and the same arity 3, so nat_diff compares their arguments pairwise: arg 0 is 300 * 1000
-- against the variable n (App vs Rel: R1's other leaf; the argument's own cast succeeds), then arg 1 is n against
-- pmod 70000 69999 (planted as Nat.mod, refused by the kernel: the whole argument keeps Lean's term)
def np3b (_ _ m : Nat) : Nat := m
theorem o_refused2 (n : Nat) (h : Q 65536 (np3 (300 * 1000) n n)) : Q 65536 (np3b n (pmod 70000 69999) n) := h

-- two open places in one argument, sharing one sub-term: one evaluation (evals), two holes
def pp2 (_ b : Int) : Int := b
theorem o_two (x : Int) (h : Q 65536 (pp2 (ip x (100 * 1000)) (ip x (100 * 1000)))) :
    Q 65536 (pp2 (ip3 x x 100000) (ip3 x x 100000)) := h

-- the relevant pass (rel_transport): an entry with a relevant cast (the Fin pair of `ite`'s instance, as in
-- RLI434RelCast) and a G-open SProp place: o_rel_a at the value's own type, o_rel_b in an argument whose expected
-- type holds the relevantly cast argument, with the place's closed sub-term inside it
theorem lt65535 : 65535 < UInt32.size := by decide
theorem o_rel_a (c : Char) (x : Int) (h : Q 65536 ((100 : Int) * 1000)) : Q 65536 (ip x 100000) :=
  (fun (_ : Nat) => h) (@ite Nat (c.val ≤ 65535) (UInt32.decLe c.val (UInt32.ofNatLT 65535 lt65535)) 1 2)
theorem gg (n : Nat) (_ : Q 65536 (np 0 n)) : True := trivial
theorem o_rel_b (c : Char) (m : Nat)
    (h : Q 65536 (np3 m m (@ite Nat (c.val ≤ 65535) (UInt32.decLe c.val (UInt32.ofNatLT 65535 lt65535)) (300 * 1000) 2))) :
    True :=
  gg (@ite Nat (c.val ≤ 65535) (UInt32.decLe c.val (UInt32.ofNatLT 65535 lt65535)) (300 * 1000) 2) h

-- the rule of the two sides: a closed sub-term that occurs on both sides of an open place is replaced on both or on
-- neither. ipd returns the first field of its record, so that 100 * 1000 sits at DP.mk's first argument, a dependent
-- position the search does not go into.
def ipd (_ : Int) (d : DP) : Int := d.n
-- on both sides, found by both searches: replaced on both (the argument's own lemma and the expected type's); replaced
-- on one side only, the kernel would convert 100000 with 100 * 1000 and compute the product on the unary Nat
theorem o_bs_both (x : Int) (h : Q 65536 (ip x (100 * 1000))) : Q 65536 (ip3 x x (100 * 1000)) := h
-- on both sides, the expected type's at a dependent position: replaced on neither; the kernel converts the two sides
-- as without the pass, each holding 100 * 1000
theorem o_bs_neither (x : Int) (e : (100 : Int) * 1000 = 100 * 1000) (h : Q 65536 (ip x (100 * 1000))) :
    Q 65536 (ipd x (DP.mk (100 * 1000) e)) := h
-- one sub-term at two positions of the argument's side, and at a dependent position of the expected type's: neither
theorem o_bs_two (x : Int) (e : (100 : Int) * 1000 = 100 * 1000) (h : Q 65536 (ip3 x (100 * 1000) (100 * 1000))) :
    Q 65536 (ipd x (DP.mk (100 * 1000) e)) := h
-- the shape of a matcher of Lean's library (UInt32.toNat.inj's): o_u32.match_1 is a definition whose type is a
-- proposition, and its open places hold 2 ^ 32 (the bound of BitVec 32's Fin) on both sides, at a position the search
-- goes into on one side and not on the other; replaced on one side only, the kernel computes 2 ^ 32 on the unary Nat
theorem o_u32 : ∀ {a b : UInt32}, a.toNat = b.toNat → a = b
  | ⟨⟨_, _⟩⟩, ⟨⟨_, _⟩⟩, rfl => rfl

-- the shape of a corpus entry: the argument's side holds a closed product, and the expected side is a constant whose
-- body is that side, so the product sits on the expected side too, one unfolding down, where the search does not
-- look. Replaced on neither: the kernel unfolds wlo and finds the two sides equal; with the product at its value on
-- the argument's side only, it would compute (8 * 1024) * 1024 on the unary Nat (a stack overflow, as o_big at the
-- head).
def wlo (v : Int) : Int := v - (8 * 1024) * 1024
theorem o_fold (x : Int) (h : Q 65536 (x - (8 * 1024) * 1024)) : Q 65536 (wlo x) := h

-- the occurrence on the other side below Nat.succ (an application of one argument, which the search takes for a
-- literal and does not walk): found by the rule, replaced on neither
-- (np3 and np4 drop both, so that the kernel never computes the product)
def np4 (_ _ _ m : Nat) : Nat := m
theorem o_succ (n : Nat) (h : Q 65536 (np3 (100 * 1000) n n)) : Q 65536 (np4 n (Nat.succ (100 * 1000)) n n) := h

-- one side holds the sub-term twice: where the search goes (ipd3's last argument) and where it does not (DP.mk's
-- first argument, a dependent position). o_dup: the other side's search finds it too: replaced on both, where the
-- searches found it (the shape of a corpus entry, whose atoms hold a product in an `if`'s condition and in its
-- branches; the occurrence the search does not reach stays). o_own: the other side holds the value: replaced where
-- found (the side that found a sub-term is not read for its other occurrences).
def ipd3 (_ : Int) (d : DP) (_ : Int) : Int := d.n
theorem o_dup (x : Int) (e : (100 : Int) * 1000 = 100 * 1000) (h : Q 65536 (ip x (100 * 1000))) :
    Q 65536 (ipd3 x (DP.mk (100 * 1000) e) (100 * 1000)) := h
theorem o_own (x : Int) (e : (100 : Int) * 1000 = 100 * 1000)
    (h : Q 65536 (ipd3 x (DP.mk (100 * 1000) e) (100 * 1000))) : Q 65536 (ip x 100000) := h

-- a sub-term that is not replaced covers nothing: 100 * 1000 + 1 (the argument's side, IP.mk's second argument) is
-- in the body of wq, the expected side's head, so it is not replaced; then 100 * 1000 (the expected side, wq's last
-- argument) occurs on the argument's side inside it, at no replacement: replaced on neither
structure IP where
  a : Int
  b : Int
def wq (v : Int) (_ _ : Int) : IP := IP.mk v (100 * 1000 + 1)
theorem o_fix (x : Int) (h : Q 65536 (IP.mk x (100 * 1000 + 1))) : Q 65536 (wq x x (100 * 1000)) := h

-- two open places of one argument hold one sub-term, and the rule decides each place by itself: at pp2's first
-- argument both sides hold it where the search goes (replaced on both), at its second the expected side holds it in
-- DP.mk (replaced on neither)
theorem o_places (x : Int) (e : ((8 : Int) * 1024) * 1024 = (8 * 1024) * 1024)
    (h : Q 65536 (pp2 (ip x ((8 * 1024) * 1024)) (ip x ((8 * 1024) * 1024)))) :
    Q 65536 (pp2 (ip3 x x ((8 * 1024) * 1024)) (ipd x (DP.mk ((8 * 1024) * 1024) e))) := h

-- the other side is itself replaced: the argument's side is one closed sub-term (100 * 1000 + 1) that holds the
-- expected side's sub-term (100 * 1000); both are replaced (the argument's side is read with its replacements made)
theorem o_inner (x : Int) (h : Q 65536 ((100 : Int) * 1000 + 1)) : Q 65536 (ip3 x (100 * 1000) 100001) := h

-- the expected side's lemma is not generated after the argument's own cast is built (tests/litarith_open.v declares
-- RLI434O_o_taken__nat_eq_2 before it imports this row, so that id is taken): the whole argument keeps Lean's term,
-- the argument's own cast included. ip3 and ip4 drop both products, so that the kernel never computes them.
def ip4 (_ _ _ y : Int) : Int := y
theorem o_taken (x : Int) (h : Q 65536 (ip3 x (100 * 1000) x)) : Q 65536 (ip4 x x (125 * 800) x) := h

-- G-let (tests/litarith_let.v): a let's value transported to its declared type. The value's type and the let's
-- declared type differ as an argument's type and its domain do. big, big17 and m100 are constants, so that each pair
-- of the first rows is a closed pair of different heads (a constant against a literal), the shape of a corpus entry.
def big : Int := (2 : Int) ^ (23 : Nat)
def big17 : Int := (2 : Int) ^ (17 : Nat)
def m100 : Int := (100 : Int) * 1000

-- a closed pair: rfl's type is big = big, the let's is big = 8388608; the kernel would compute 2 ^ 23 on the unary Nat
theorem l_pair : True :=
  let h : big = 8388608 := rfl
  trivial
-- the value is a variable (not closed), its type the same pair: cast, as an argument is
theorem l_openval (hb : big = big) : True :=
  let h : big = 8388608 := hb
  trivial
-- an open place at a let (G-open's rule at a let as at an argument): the value is cast along its own type
theorem l_open (x : Int) (h0 : Q 65536 (ip x (100 * 1000))) : True :=
  let h : Q 65536 (100000 : Int) := h0
  trivial
-- the two types differ at a place that holds a variable and no closed sub-term with an operation: left as it is
theorem l_var (x : Int) (h0 : Q 65536 (ip x m100)) : True :=
  let h : Q 65536 (100000 : Int) := h0
  trivial
-- a relevant let (its type is data): left as it is
def l_rel (j : Fin (100 * 1000)) : Nat :=
  let i : Fin 100000 := j
  i.val
-- a pair that gets no lemma (o_no's)
theorem l_no (h0 : Q 65536 (if (300 * 1000 : Nat) = 0 then (1 : Nat) else 2)) : True :=
  let h : Q 65536 (2 : Nat) := h0
  trivial
-- a lemma the kernel refuses (o_refused's pair, in litarith_open_planted.ndjson): the let keeps Lean's value
theorem l_refused (n : Nat) (h0 : Q 65536 (np3 (300 * 1000) (pmod 70000 69999) n)) : True :=
  let h : Q 65536 (np n n) := h0
  trivial
-- the limits: a pair of its own (its lemma is declared in each limit row); 2 ^ 17 is small enough for the kernel to
-- compute, so that the row imports with no cast below the cap
theorem l_cap : True :=
  let h : big17 = 131072 := rfl
  trivial
-- an entry with a relevant cast (o_rel_a's) and a let's cast: the relevant pass casts the let at the same place
theorem l_rel_a (c : Char) (hb : big = big) : True :=
  (fun (_ : Nat) => (let h : big = 8388608 := hb; trivial))
    (@ite Nat (c.val ≤ 65535) (UInt32.decLe c.val (UInt32.ofNatLT 65535 lt65535)) 1 2)

-- Repeat proof lets before a relevant cast so that recording those sites can
-- determine whether the relevant pass completes within the total step budget.
macro "proofLets " n:num " from " h:term " then " b:term : term => do
  let mut body := b
  for _ in [:n.getNat] do
    body ← `(let h' : big = 8388608 := $h; $body)
  return body

-- A small record makes the fallback conversion cheap when the budget
-- excludes the relevant pass. Only the let-site charges distinguish the runs.
structure SiteWord where
  val : Fin 5

def siteRaw (n : Nat) (h : n < 5) : SiteWord := ⟨⟨n, h⟩⟩
def siteMod (n : Nat) : SiteWord := ⟨⟨n % 5, Nat.mod_lt _ (by decide)⟩⟩
instance : LE SiteWord := ⟨fun a b => a.val.val ≤ b.val.val⟩
def siteDec (a b : SiteWord) : Decidable (a ≤ b) := Nat.decLe a.val.val b.val.val
theorem siteLt : 3 < 5 := by decide

theorem l_sites32 (x : SiteWord) (hb : big = big) : True :=
  proofLets 32 from hb then
    (fun (_ : Nat) => True.intro)
      (@ite Nat (x ≤ siteMod 3) (siteDec x (siteRaw 3 siteLt)) 1 2)

-- The first sub-term is reconsidered after the second has been dropped.
theorem o_fix_rev (x : Int) (h : Q 65536 (wq x x (100 * 1000))) :
    Q 65536 (IP.mk x (100 * 1000 + 1)) := h

-- A closed lambda contains an operation but has function type. Search its body.
def ofun (_ : Int) (f : Int → Int) : Int → Int := f
def ofun3 (_ _ : Int) (f : Int → Int) : Int → Int := f
theorem o_notdata (x : Int) (h : Q 65536 (ofun x (fun y => ip y (100 * 1000)))) :
    Q 65536 (ofun3 x x (fun y => ip y 100000)) := h

-- The inner proof let is in the outer let's value, before the outer cast.
theorem l_nested (hb : big = big) (hc : big17 = big17) : True :=
  let h : big17 = 131072 := (let k : big = 8388608 := hb; hc)
  True.intro

-- The binder is irrelevant even though the result is data.
def l_data (hb : big = big) : Nat :=
  let h : big = 8388608 := hb
  0

-- An open place remains unsearched in a data definition.
def l_data_open (x : Int) (hb : Q 65536 (ip x (100 * 1000))) : Nat :=
  let h : Q 65536 (100000 : Int) := hb
  0

private theorem sameIte (p : Prop) (d : Decidable p) (v : Int) : @ite Int p d v v = v :=
  match d with
  | .isTrue _ => rfl
  | .isFalse _ => rfl

theorem hSite (x : SiteWord) :
    @ite Int (x ≤ siteMod 3) (siteDec x (siteRaw 3 siteLt)) big17 big17 = big17 :=
  sameIte (x ≤ siteMod 3) (siteDec x (siteRaw 3 siteLt)) big17

-- Only the declared type of h is walked. A relevant cast there leaves a
-- Rel hole with no matching Fin hole, so the let cast cannot be reproduced.
theorem l_rel_miss (x : SiteWord) : True :=
  let h : @ite Int (x ≤ siteMod 3) (siteDec x (siteRaw 3 siteLt)) big17 big17 = 131072 := hSite x
  True.intro

-- The alias chains below cost a step per alias, then one unfolding and
-- one beta step to reach IP.mk.
def unfoldValue : Int → IP := fun x => IP.mk x 100000
def unfoldSame : Int → IP := fun x => IP.mk x (((8 : Int) * 1024) * 1024)

def unfoldValue1 : Int → IP := unfoldValue
def unfoldValue2 : Int → IP := unfoldValue1
def unfoldValue3 : Int → IP := unfoldValue2
def unfoldValue4 : Int → IP := unfoldValue3
def unfoldValue5 : Int → IP := unfoldValue4
def unfoldValue6 : Int → IP := unfoldValue5
def unfoldValue7 : Int → IP := unfoldValue6
def unfoldValue8 : Int → IP := unfoldValue7
def unfoldValue9 : Int → IP := unfoldValue8
def unfoldValue10 : Int → IP := unfoldValue9
def unfoldValue11 : Int → IP := unfoldValue10
def unfoldValue12 : Int → IP := unfoldValue11
def unfoldValue13 : Int → IP := unfoldValue12
def unfoldValue14 : Int → IP := unfoldValue13
def unfoldValue15 : Int → IP := unfoldValue14
def unfoldValue16 : Int → IP := unfoldValue15
def unfoldValue17 : Int → IP := unfoldValue16
def unfoldValue18 : Int → IP := unfoldValue17
def unfoldValue19 : Int → IP := unfoldValue18
def unfoldValue20 : Int → IP := unfoldValue19
def unfoldValue21 : Int → IP := unfoldValue20
def unfoldValue22 : Int → IP := unfoldValue21
def unfoldValue23 : Int → IP := unfoldValue22
def unfoldValue24 : Int → IP := unfoldValue23
def unfoldValue25 : Int → IP := unfoldValue24
def unfoldValue26 : Int → IP := unfoldValue25
def unfoldValue27 : Int → IP := unfoldValue26
def unfoldValue28 : Int → IP := unfoldValue27
def unfoldValue29 : Int → IP := unfoldValue28
def unfoldValue30 : Int → IP := unfoldValue29
def unfoldValue31 : Int → IP := unfoldValue30
def unfoldValue32 : Int → IP := unfoldValue31
def unfoldValue33 : Int → IP := unfoldValue32
def unfoldValue34 : Int → IP := unfoldValue33
def unfoldValue35 : Int → IP := unfoldValue34
def unfoldValue36 : Int → IP := unfoldValue35
def unfoldValue37 : Int → IP := unfoldValue36
def unfoldValue38 : Int → IP := unfoldValue37
def unfoldValue39 : Int → IP := unfoldValue38
def unfoldValue40 : Int → IP := unfoldValue39
def unfoldValue41 : Int → IP := unfoldValue40
def unfoldValue42 : Int → IP := unfoldValue41
def unfoldValue43 : Int → IP := unfoldValue42
def unfoldValue44 : Int → IP := unfoldValue43
def unfoldValue45 : Int → IP := unfoldValue44
def unfoldValue46 : Int → IP := unfoldValue45
def unfoldValue47 : Int → IP := unfoldValue46
def unfoldValue48 : Int → IP := unfoldValue47
def unfoldValue49 : Int → IP := unfoldValue48
def unfoldValue50 : Int → IP := unfoldValue49
def unfoldValue51 : Int → IP := unfoldValue50
def unfoldValue52 : Int → IP := unfoldValue51
def unfoldValue53 : Int → IP := unfoldValue52
def unfoldValue54 : Int → IP := unfoldValue53
def unfoldValue55 : Int → IP := unfoldValue54
def unfoldValue56 : Int → IP := unfoldValue55
def unfoldValue57 : Int → IP := unfoldValue56
def unfoldValue58 : Int → IP := unfoldValue57
def unfoldValue59 : Int → IP := unfoldValue58
def unfoldValue60 : Int → IP := unfoldValue59
def unfoldValue61 : Int → IP := unfoldValue60
theorem o_whd_value_63 (x : Int) (h : Q 65536 (IP.mk x (100 * 1000))) : Q 65536 (unfoldValue61 x) := h
def unfoldValue62 : Int → IP := unfoldValue61
theorem o_whd_value_64 (x : Int) (h : Q 65536 (IP.mk x (100 * 1000))) : Q 65536 (unfoldValue62 x) := h
def unfoldValue63 : Int → IP := unfoldValue62
theorem o_whd_value_65 (x : Int) (h : Q 65536 (IP.mk x (100 * 1000))) : Q 65536 (unfoldValue63 x) := h

def unfoldSame1 : Int → IP := unfoldSame
def unfoldSame2 : Int → IP := unfoldSame1
def unfoldSame3 : Int → IP := unfoldSame2
def unfoldSame4 : Int → IP := unfoldSame3
def unfoldSame5 : Int → IP := unfoldSame4
def unfoldSame6 : Int → IP := unfoldSame5
def unfoldSame7 : Int → IP := unfoldSame6
def unfoldSame8 : Int → IP := unfoldSame7
def unfoldSame9 : Int → IP := unfoldSame8
def unfoldSame10 : Int → IP := unfoldSame9
def unfoldSame11 : Int → IP := unfoldSame10
def unfoldSame12 : Int → IP := unfoldSame11
def unfoldSame13 : Int → IP := unfoldSame12
def unfoldSame14 : Int → IP := unfoldSame13
def unfoldSame15 : Int → IP := unfoldSame14
def unfoldSame16 : Int → IP := unfoldSame15
def unfoldSame17 : Int → IP := unfoldSame16
def unfoldSame18 : Int → IP := unfoldSame17
def unfoldSame19 : Int → IP := unfoldSame18
def unfoldSame20 : Int → IP := unfoldSame19
def unfoldSame21 : Int → IP := unfoldSame20
def unfoldSame22 : Int → IP := unfoldSame21
def unfoldSame23 : Int → IP := unfoldSame22
def unfoldSame24 : Int → IP := unfoldSame23
def unfoldSame25 : Int → IP := unfoldSame24
def unfoldSame26 : Int → IP := unfoldSame25
def unfoldSame27 : Int → IP := unfoldSame26
def unfoldSame28 : Int → IP := unfoldSame27
def unfoldSame29 : Int → IP := unfoldSame28
def unfoldSame30 : Int → IP := unfoldSame29
def unfoldSame31 : Int → IP := unfoldSame30
def unfoldSame32 : Int → IP := unfoldSame31
def unfoldSame33 : Int → IP := unfoldSame32
def unfoldSame34 : Int → IP := unfoldSame33
def unfoldSame35 : Int → IP := unfoldSame34
def unfoldSame36 : Int → IP := unfoldSame35
def unfoldSame37 : Int → IP := unfoldSame36
def unfoldSame38 : Int → IP := unfoldSame37
def unfoldSame39 : Int → IP := unfoldSame38
def unfoldSame40 : Int → IP := unfoldSame39
def unfoldSame41 : Int → IP := unfoldSame40
def unfoldSame42 : Int → IP := unfoldSame41
def unfoldSame43 : Int → IP := unfoldSame42
def unfoldSame44 : Int → IP := unfoldSame43
def unfoldSame45 : Int → IP := unfoldSame44
def unfoldSame46 : Int → IP := unfoldSame45
def unfoldSame47 : Int → IP := unfoldSame46
def unfoldSame48 : Int → IP := unfoldSame47
def unfoldSame49 : Int → IP := unfoldSame48
def unfoldSame50 : Int → IP := unfoldSame49
def unfoldSame51 : Int → IP := unfoldSame50
def unfoldSame52 : Int → IP := unfoldSame51
def unfoldSame53 : Int → IP := unfoldSame52
def unfoldSame54 : Int → IP := unfoldSame53
def unfoldSame55 : Int → IP := unfoldSame54
def unfoldSame56 : Int → IP := unfoldSame55
def unfoldSame57 : Int → IP := unfoldSame56
def unfoldSame58 : Int → IP := unfoldSame57
def unfoldSame59 : Int → IP := unfoldSame58
def unfoldSame60 : Int → IP := unfoldSame59
def unfoldSame61 : Int → IP := unfoldSame60
theorem o_whd_same_63 (x : Int) (h : Q 65536 (IP.mk x (((8 : Int) * 1024) * 1024))) : Q 65536 (unfoldSame61 x) := h
def unfoldSame62 : Int → IP := unfoldSame61
theorem o_whd_same_64 (x : Int) (h : Q 65536 (IP.mk x (((8 : Int) * 1024) * 1024))) : Q 65536 (unfoldSame62 x) := h
def unfoldSame63 : Int → IP := unfoldSame62
theorem o_whd_same_65 (x : Int) (h : Q 65536 (IP.mk x (((8 : Int) * 1024) * 1024))) : Q 65536 (unfoldSame63 x) := h

-- Lean Transport Check Charges at the argument's own cast (tests/litarith_open_check.v): each cast of the argument
-- along its own type's sub-terms pays for the values it places and keeps room only for the sub-terms they replace.
-- o_own_big (o_nat's shape): the value of 10 ^ 18 (its binary literal) holds more nodes than the power does;
-- o_own_two: two sub-terms on the argument's side, the first one's value larger than its sub-term and placed in the
-- motive of the second
theorem o_own_big (n : Nat) (h : Q 65536 (np n ((10 : Nat) ^ 18))) : Q 65536 (np3 n n 1000000000000000000) := h
theorem o_own_two (n : Nat) (h : Q 65536 (np3 ((10 : Nat) ^ 18) (100 * 1000) n)) : Q 65536 (np n n) := h

-- the other side's head is a local definition (a let of the value): the rule unfolds it in its context and finds the
-- product there, so the product is replaced on neither side; replaced on the argument's side only, the kernel would
-- unfold the let and compute the product on the unary Nat
theorem gq (d : IP) (_ : Q 65536 d) : True := trivial
theorem o_lethead (x : Int) (h : Q 65536 (IP.mk x (((8 : Int) * 1024) * 1024))) : True :=
  let f : Int → IP := fun y => IP.mk y (((8 : Int) * 1024) * 1024)
  gq (f x) h

end RLI434O
