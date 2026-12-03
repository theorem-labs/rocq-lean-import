(** The parts of README, "Rocq ids", that read no importer state: the projection form of a Lean value (item 6), the
    keys of a structure's fields (item 5), what the parse-only pass keeps of an export (item 9), whether a structure
    is a record at instance 0 (check (B)'s test, item 9), the objects [Lean Check Ids] enumerates, the one reader of
    the vector files of [Lean Check Ids Vectors] and [Lean Check Bindings], and [Lean Check Ids Vectors] (item 10). *)

open LeanExpr

(** {1 Projection form (item 6)} *)

type proj_shape
(** The shape of a definition's Lean value, as the projection-form test reads it. *)

val is_projection_of : ind -> int -> entry -> bool
(** [is_projection_of ind m e]: whether the Lean entry [e] is the projection function of field [m] of [ind]. *)

(** {1 Field keys (item 5)} *)

val record_fields : ind -> LeanName.t list option
(** The fields of the type when it has one constructor and no index (its Lean type, after the parameters, is a
    [Sort]): the types whose fields have keys. The pass, [Lean Check Ids] and the import read this one test. *)

(** The key of a field of a single-constructor inductive type S with no index: [ByName (S ++ f)], its projection is
    id(S.f, i); [ByIndex], it is the index-keyed id of (S, m, i). *)
type key = ByName of LeanName.t | ByIndex

val decide_keys : ind -> LeanName.t list -> nonproj:(LeanName.t -> int -> bool) -> key array
(** [decide_keys ind fields ~nonproj]: the key of each field [fields] of [ind]: [ByIndex] for an anonymous or
    hygienic name (not one string component), a name of another field too, or one that makes S.f the name of S's
    constructor or of one of its recursors, or when [nonproj (S.f) m] (the Lean entries read hold an entry S.f not
    in projection form); else [ByName (S.f)]. *)

(** {1 The parse-only pass (item 9)} *)

(** What the pass keeps of an entry. *)
type pass_entry =
  | PDef of int * proj_shape  (** a definition, theorem or opaque: its number of universe parameters, its value *)
  | PAx of int
  | PInd of ind
  | PQuot

val pass_entry_of : entry -> pass_entry

val pass_by_name : (LeanName.t * pass_entry) list -> pass_entry LeanName.Map.t
(** The entries of the pass by name, the first of a repeated name. *)

val nonproj_of : pass_entry LeanName.Map.t -> LeanName.Set.t
(** The pass's result: the names S.f of the entries of the export that are not in projection form, over the
    single-constructor inductive types S with no index of the export and their fields f that a key by name could
    name (one string component, not repeated, S.f neither S's constructor nor one of its recursors). *)

(** {1 Record at instance 0 (item 9)} *)

(** Whether S is a record at instance 0, where no universe parameter is SProp, as Rocq's rule decides it, read on
    S's Lean entry with no instance read or declared (check (B)'s test at save and at a merge). *)
type record_test =
  | Record
  | No_record
      (** not one constructor and a Sort (no keys), no field, a recursive type, or a proposition with a field that is
          no proof *)
  | Undecided of int
      (** a proposition with a field whose type the head rule below cannot read (the first such field's index), and
          no field known to be no proof *)

val record_at_0 : type_of:(LeanName.t -> (expr * LeanName.t list) option) -> ind -> record_test
(** [record_at_0 ~type_of ind], for a type with keys ([record_fields] is [Some]): S ([ind]) is a record when its
    constructor has a field, no field's type mentions S, and, when its Lean sort is Prop, every field's type is a
    proposition, read from its head: a Sort is none, a Pi is one when its codomain is, a parameter, a field or a
    constant applied to n arguments is one when its type ([type_of c]: the Lean type of the constant [c] and its
    universe parameters) past n Pis is [Sort l], [l] Prop. *)

(** {1 Lean Check Ids} *)

val rocq_label_suffixes : string list
(** The words after [X_] of the labels Rocq declares itself for an imported inductive type of id [X] (item 8):
    [rect], [ind], [rec], [sind] and each of them followed by [_nodep], from [LeanName.eliminator_words]. *)

(** An object of an export, as [Lean Check Ids] enumerates them. *)
type obj_key =
  | KEntry of LeanName.t * int
  | KLemma of LeanName.t * [ `Nat | `Rel ] * int
  | KCtor of LeanName.t * int
  | KScheme of LeanName.t * int
  | KField of LeanName.t * int * int

val pr_obj_key : obj_key -> Pp.t

(** {1 Vector files (item 10)} *)

val fail_line : string -> int -> Pp.t -> 'a
(** [fail_line f lnum why] fails with "line <lnum> of <f>: <why>": the failure at a line of a file that
    [Lean Check Ids Vectors] or [Lean Check Bindings] reads. *)

val with_file : command:string -> string -> (in_channel -> 'a) -> 'a
(** [with_file ~command f k]: [k] on the file [f] opened (binary), closed after [k] returns or raises; fails with
    [command] (the command's name) and the system's message when [f] cannot be opened. [fold_vectors] and
    [Lean Check Bindings] open their files with it. *)

(** A line of a vector file: its four fields and [v_fail], the failure that names the line ([fail_line]). *)
type vector_line = { v_fail : 'a. Pp.t -> 'a; v_name : string; v_inst : string; v_tag : string; v_target : string }

val fold_vectors : command:string -> string -> (vector_line -> 'acc -> 'acc) -> 'acc -> int * 'acc
(** [fold_vectors ~command f line acc], the one reader of the vector files: [line l] on each line [l] of the file [f]
    in order, [<name>\t<instance>\t<tag>\t<target>], from [acc]; fails, naming the line, at a line that has not four
    fields, and with [command] when [f] cannot be opened ([with_file]). The number of lines and the last [acc]. *)

val bound_tag : string -> string option
(** [bound_tag tag]: [Some k] for a tag [bound:<k>], [k] the text after "bound:" (["-"] for [bound:-]); else
    [None]. *)

val check_vectors : binding:(LeanName.t -> int -> int option -> (string * int option) option) -> string -> unit
(** [check_vectors ~binding "<file>"] ([Lean Check Ids Vectors]): each line [<name>\t<instance>\t<tag>\t<target>]
    of the vector file (item 10, [fold_vectors]): fails, naming the line, at the first line that cannot be read, whose
    id decodes to no object or is not the importer's id of its name, instance and tag, or, for a binding line
    ([bound:<k>]), whose library constant is not the one [binding name instance k] gives (the importer's
    registrations: the constant's full path and, for a constructor, its position; [k], a constructor's position,
    [None] for [bound:-]). A [-] line of a name [binding name instance None] binds, a constructor's too, fails too,
    and so does a [bound:-] line of a constructor, which gives no position. Prints [vectors: <n> lines]. *)
