
module U : sig
  type t = Prop | Succ of t | Max of t * t | IMax of t * t | UNamed of LeanName.t
end

type binder_kind =
  | NotImplicit
  | Maximal
  | NonMaximal
  | Typeclass  (** WRT Coq, Typeclass is like Maximal. *)

type expr =
  | Bound of int
  | Sort of U.t
  | Const of LeanName.t * U.t list
  | App of expr * expr
  | Let of { name : LeanName.t; ty : expr; v : expr; rest : expr }
      (** Let: undocumented in export_format.md *)
  | Lam of binder_kind * LeanName.t * expr * expr
  | Pi of binder_kind * LeanName.t * expr * expr
  | Proj of LeanName.t * int * expr  (** Proj: name of ind, field, term *)
  | Nat of string
      (** A natural number literal: the decimal string of its value that [LeanParseShared.nat_lit] writes, and
          the term builder of lean.ml reads with [Z.of_string]; a string, not a [Z.t], for the reason stated at
          [lean_obj] in lean.ml. *)
  | String of string

type def = { name : LeanName.t; ty : expr; body : expr; univs : LeanName.t list; }
type ax = { name : LeanName.t; ty : expr; univs : LeanName.t list }

(** A recursor of an inductive type's block, as the export gives it. *)
type recursor = {
  rec_name : LeanName.t;
  rec_nunivs : int;  (** its number of universe parameters *)
  rec_motive : U.t option;
      (** The sort that its first motive ranges over: the sort that ends the type of the binder after the
          recursor's parameters, as the NDJSON export's recursor type gives it. [None] when the export does not
          give the recursor's type (a text export), or the type has no such binder or no sort at its end. Lean
          v4.34.0's kernel lets a type eliminate into any sort exactly when this is a universe parameter of the
          recursor's own, and only into [Prop] when it is [Prop]. *)
}

type ind = {
  name : LeanName.t;
  params : (binder_kind * LeanName.t * expr) list;
  ty : expr;
  ctors : (LeanName.t * expr) list;
  raw_ctors : (LeanName.t * expr) list;
      (** Unstripped constructor types as the export gives them, keeping parameter binders for predeclared checks. *)
  univs : LeanName.t list;
  recs : recursor list;
      (** The recursors of the type's block: the NDJSON export's [recs]; in a text export, which lists none,
          [name.rec] with one more universe parameter than the type and no motive sort. *)
}

type notation_kind = Prefix | Infix | Postfix

type notation = {
  kind : notation_kind;
  head : LeanName.t;
  level : int;
  token : string;
}

type entry = Def of def | Ax of ax | Ind of ind | Quot of LeanName.t

type action = Entry of entry | Nota of notation
