open Names

(** A Lean name: its components, innermost first. A string component is its raw text, well-formed UTF-8; nothing is
    cleaned when a component is appended. *)
type comp = Str of string | Num of int

type t = private comp list

exception Malformed_utf8
(** A string component that is not well-formed UTF-8 (README, "Rocq ids", item 0). *)

val anon : t

val append : t -> string -> t
(** Raises [Malformed_utf8] on a string that is not well-formed UTF-8. *)

val append_list : t -> string list -> t
val append_num : t -> int -> t
(** A number component; [Invalid_argument] on a negative number. *)

val concat : t -> t -> t
(** [concat s f] is [S ++ f]. *)

val split_last : t -> (t * comp) option
val equal : t -> t -> bool

(** The importer's text of a name before ids followed README, "Rocq ids" (item 7, L(n)), byte for byte as before:
    messages, binder and universe names. *)

val to_coq_string : t -> string
val to_lean_string : t -> string
val to_id : t -> Id.t
val to_name : t -> Name.t
val pp : t -> Pp.t

(** README, "Rocq ids". *)

val rocq_id : t -> int -> Id.t
(** id(n, i); refuses an anonymous name. *)

val field_id : t -> int -> int -> Id.t
(** [field_id s m i]: the index-keyed id of the projection of field [m] of [s] at instance [i]. *)

val lemma_id : Id.t -> [ `Nat | `Rel ] -> int -> Id.t
(** [lemma_id e pass k]: the [k]-th lemma of the pass [pass] of the entry of id [e]. *)

val registration_key : t -> int -> string
(** ["lean." ^ L(n)], then ["_inst" ^ i] when [i > 0] (item 7). *)

val to_json : t -> string
(** n as a JSON array (item 10). *)

type decoded = Obj of t * int | Field of t * int * int | Lemma of decoded * [ `Nat | `Rel ] * int

val of_rocq_id : Id.t -> decoded option
(** The left inverse of [rocq_id], [field_id] and [lemma_id]: [Field (s, i, m)] for [field_id s m i]. *)

module Set : CSet.S with type elt = t
module Map : CMap.ExtS with type key = t and module Set := Set
