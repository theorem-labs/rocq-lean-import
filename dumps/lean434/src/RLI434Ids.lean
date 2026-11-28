-- The red export of the Rocq ids (README.md, "Rocq ids"): dumps/lean434/ids.ndjson, its row in
-- dumps/lean434/README.md giving the roots, in this order, and the lines appended to the export.
structure RLINP where
  x : Nat
structure RLINQ where
  x : Nat
structure RLIN.Pu where
  u : Nat
structure RLIN.Tp : Type where
  h : True
structure RLIN.Pr : Prop where
  h1 : True
  h2 : True
structure RLIN.Pv where
  private x : Nat
structure RLINI where
  x : Nat
  y : Nat
structure RLINU.{u, v} (α : Sort u) (β : Sort v) : Type where
  x : Nat
structure RLINO (α β : Type) where
  x : α
inductive RLINA
  | mk (x : Nat)
axiom RLINA.x : Nat
def RLIN.W.v : Nat := 0
inductive RLIN.W
  | mk (v : Nat)
inductive RLIN.W2
  | mk (v : Nat)
def RLIN.W2.v : Nat := 0
inductive RLIN.T
  | a
  | b (t : RLIN.T)
inductive RLIN.Or2 : Prop
  | a
  | b
def RLIN.«A».«_b» : Nat := 0
def RLIN.«A_».b : Nat := 0
def RLIN.ofNat.inj : Nat := 0
def RLIN.ofNat_inj : Nat := 0
def RLIN.Foo.x_inst1 : Nat := 0
def RLIN.Foo.x.{u} (α : Sort u) : Nat := 0
def RLIN.useFoo : Nat := RLIN.Foo.x.{0} True
def RLIN.low.add : Nat := 0
def RLIN.low_add : Nat := 0
def RLIN.«a@__at__» : Nat := 0
def RLIN.«a__at__@» : Nat := 0
def RLIN.«a@b» : Nat := 0
def RLIN.«a?» : Nat := 0
def RLIN.«a!» : Nat := 0
def RLIN.«a\b» : Nat := 0
def RLIN.«a/b» : Nat := 0
def RLIN.«a^b» : Nat := 0
def RLIN.«a(b» : Nat := 0
def RLIN.«a)o» : Nat := 0
def RLIN.«a:» : Nat := 0
def RLIN.«a=b» : Nat := 0
def RLIN.«α» : Nat := 0
def RLIN.«x𝔸» : Nat := 0
private def RLIN.pv : Nat := 0
def RLIN.«a+b» : Nat := 0
def RLIN.T.lift_rec : Nat := 0
