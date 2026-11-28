(** The parts of README, "Rocq ids", that read no importer state: the projection form of a Lean value (item 6), the
    keys of a structure's fields (item 5), what the parse-only pass keeps of an export (item 9), the objects
    [Lean Check Ids] enumerates, and [Lean Check Ids Vectors] (item 10). *)

open LeanExpr

(** {1 Projection form (item 6)} *)

(** The shape of a definition's Lean value: lambdas around the projection of a field applied to the last binder
    ([Shape]), with that binder's type and the definition's universe parameters; [NotProj] for any other value. *)
type proj_shape =
  | NotProj
  | Shape of { lams : int; ind : LeanName.t; field : int; last_ty : expr; univs : LeanName.t list }

val shape_of : LeanName.t list -> expr -> proj_shape
(** [shape_of univs body]: the shape of the value [body] of a definition of universe parameters [univs]. *)

val shape_is_projection : proj_shape -> s:LeanName.t -> np:int -> nunivs:int -> m:int -> bool
(** Whether a definition of this shape is the projection function of field [m] of [s], an inductive type with [np]
    parameters and [nunivs] universe parameters: np + 1 lambdas whose last binder's type is [s] at the definition's
    own universe parameters in order (as many as [s] has), applied to the np bound parameters in order, around the
    projection of field [m] of [s] applied to that binder. *)

val is_projection_of : ind -> int -> entry -> bool
(** [is_projection_of ind m e]: whether the Lean entry [e] is the projection function of field [m] of [ind]. *)

(** {1 Field keys (item 5)} *)

val ctor_fields : expr -> LeanName.t list
(** The binder names of the fields of a constructor of this type (its parameters popped), in order. *)

val record_fields : ind -> LeanName.t list option
(** The fields of the type when it has one constructor and no index (its Lean type, after the parameters, is a
    [Sort]): the types whose fields have keys. The one test of it: the pass, [Lean Check Ids] and the import read
    it. *)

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

(** {1 Lean Check Ids} *)

val rocq_label_suffixes : string list
(** The words after [X_] of the labels Rocq declares itself for an imported inductive type of id [X] (item 8):
    [rect], [ind], [rec], [sind] and each of them followed by [_nodep], from [LeanName.scheme_words]. *)

(** An object of an export, as [Lean Check Ids] enumerates them. *)
type obj_key =
  | KEntry of LeanName.t * int
  | KLemma of LeanName.t * [ `Nat | `Rel ] * int
  | KCtor of LeanName.t * int
  | KScheme of LeanName.t * int
  | KField of LeanName.t * int * int

val pr_obj_key : obj_key -> Pp.t

(** {1 Lean Check Ids Vectors} *)

val check_vectors : string -> unit
(** [Lean Check Ids Vectors "<file>"]: each line [<name>\t<instance>\t<tag>\t<id>] of the vector file (item 10):
    fails, naming the line, at the first line that cannot be read, whose id decodes to no object, or whose id is not
    the importer's id of its name, instance and tag; prints [vectors: <n> lines]. *)
