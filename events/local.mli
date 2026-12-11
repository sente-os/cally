(** Instants as the system's time zone reads them, summer time included: Ptime
    alone knows no zone but the offset it is given. *)

val date : Ptime.t -> Ptime.date
(** The day an instant falls on. *)

val time : Ptime.t -> int * int
(** Its hour and minute. *)

val at : Ptime.date -> hour:int -> minute:int -> Ptime.t
(** The instant of a time of day. A day past its month's last is one of the next
    month's. *)

val next : Ptime.date -> Ptime.date
(** The day after. *)
