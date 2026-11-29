(** The debug option [Lean Transport Check Charges] of the transport pass ({!LeanNatTransport}; README, "Lean
    Transport Check Charges"), off by default. With it on, each proof builder of the pass reads the step counter of
    the part ([LeanChargedTerm.t]'s [steps]: every [tick] and [pay] lowers it, and the pair's counter by as much)
    where it starts charging ([mark]) and where it has charged ([charged_since]): the drop is what it charged, the
    walks that measured the trees it paid included. It then counts the tree it built as {!LeanChargedTerm.size}
    counts it (each node with its {!LeanChargedTerm.universe_data}), uncharged, less the trees of the proofs it was
    given (each built and checked by its own builder) and of the outer pair's own terms it placed (which the
    lemma's statement pays); a larger tree raises [Under_charge], which the pass lets through, so that the import
    refuses the entry with a message naming the builder ([refuse]). Off, a builder reads the option and the counter
    and does nothing more. *)

val enabled : unit -> bool
(** Whether the option is on. *)

(** What a builder's tree is compared with: the steps it charged, or the size of the certificate it built. *)
type measure = Steps_charged | Size

type under_charge = { builder : string; nodes : int; allowed : int; measure : measure }
(** [builder] built a tree of [nodes] nodes (less those it was given) for [allowed] of [measure]. *)

exception Under_charge of under_charge

val refuse : under_charge -> 'a
(** The entry refused ([CErrors.user_err]) with the message [Lean Transport Check Charges: <builder> built a proof of
    <nodes> nodes for <allowed> steps charged] (or [for <allowed> its size]). *)

val for_entry : (unit -> 'a) -> 'a
(** [for_entry f]: [f ()], each tree size a check counts while it runs kept, by pointer, for the checks after it (a
    term's tree size depends on the term only, and a subterm at several places still counts at each, a tree's size
    being the sum of its children's), and all forgotten when [f] returns or raises. *)

val mark : LeanChargedTerm.t -> int
(** The steps left to the part: read where a builder starts charging. *)

val charged_since : LeanChargedTerm.t -> int -> int
(** The steps charged since the [mark]. *)

val check_built : string -> ?given:Constr.t list -> ?own:Constr.t list -> int -> Constr.t -> Constr.t
(** [check_built builder ~given ~own paid res]: [res], built by [builder], which charged [paid] steps; with the option
    on, its tree less the trees of [given] and [own] at most [paid]. *)

val check_cert : LeanChargedTerm.t -> string -> ?given:Constr.t list -> int -> int -> Constr.t -> Constr.t
(** [check_cert ch builder ~given mark size res]: a certificate [res] of size [size], built by [builder] since [mark];
    with the option on, its whole tree at most [size] (a reuse pays that size again, which no check sees), then as
    [check_built] with the steps charged since [mark]. *)
