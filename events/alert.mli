(** When the system's notification says an event is coming. *)

type t =
  | Never
  | Before of int
      (** Minutes before its start; of a whole day's, which starts at midnight,
          below 0 on the day itself. *)

val equal : t -> t -> bool

val usual : all_day:bool -> t
(** A new event's: 15 minutes before, or a whole day's at 9 on the day. *)

val choices : all_day:bool -> t -> t list
(** What a person chooses from, the one chosen among them. *)

val instant : all_day:bool -> starts:Ptime.t -> t -> Ptime.t option
(** When that is, for an event that starts at an instant. *)

val of_instant : all_day:bool -> starts:Ptime.t -> Ptime.t option -> t
(** The other way: what an event's file says, as a choice. *)

val to_string :
  time:(Ptime.t -> string) -> all_day:bool -> starts:Ptime.t -> t -> string
(** As a menu names it, its times of day written by [time]. *)
