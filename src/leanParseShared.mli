open LeanExpr

module RRange : sig
  type +'a t
  (** Like Range.t, but instead of cons we append *)

  val empty : 'a t
  val length : 'a t -> int
  val append : 'a t -> 'a -> 'a t
  val get : 'a t -> int -> 'a
  (** [get r i] is the [i]th value appended, from 0; [Not_found] when [i] is
      negative or not below [length r]. *)

  val singleton : 'a -> 'a t
end

val replace_ind : LeanName.t -> int -> expr -> expr
val pop_params : int -> expr -> (binder_kind * LeanName.t * expr) list * expr
val fix_ctor : LeanName.t -> int -> expr -> expr
val quot_name : LeanName.t

val nat_lit : Z.t -> expr
(** [nat_lit z]: the literal [Nat] of the decimal string [Z.to_string z], so that equal values give equal
    expressions ("007", "7" and 7 alike). Every writer of a [Nat] builds it here; why it is a string is stated at
    [lean_obj] in lean.ml. The text parser's [#ELN] passes any integer, a negative one ("-1") included; such a literal
    is refused later, when the term is built (tests/rocqchk_literal_text.v). *)

val is_decimal_digits : string -> bool
(** Whether [s] is a non-empty string of the ASCII digits [0]-[9] and nothing else. *)

val decimal : string -> int option
(** [decimal s]: the number [s] writes when [is_decimal_digits s] holds and it fits in an [int]; [None] otherwise. *)

val with_channel : in_channel -> (in_channel -> 'a) -> 'a
(** [with_channel ch k] is [k ch], and closes [ch] after it, also when [k] raises (the exception is raised again). *)
