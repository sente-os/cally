(** An event: a file of its calendar's folder, its name the event's title, its
    facts typed attributes the volume's indexes find. *)

type t = private {
  path : string;
  title : string;
  calendar : string;  (** Its folder's name. *)
  all_day : bool;
  starts : Ptime.t;
  ends : Ptime.t;  (** After [starts]. *)
  alert : Ptime.t option;  (** When its alert is, if it has one. *)
  alerted : Ptime.t option;  (** The last alert shown. *)
}

val v :
  path:string ->
  all_day:bool ->
  starts:Ptime.t ->
  ends:Ptime.t ->
  alert:Ptime.t option ->
  alerted:Ptime.t option ->
  t option
(** None unless it ends after it starts. *)

val install : app:string -> (unit, [> Guitype_haiku.error ]) result
(** Puts events' file type in the system, opened by [app], with its columns and
    indexes, so [overlapping] finds them. *)

val read : string -> t option
(** The event in the file at a path: none when it is none. *)

val save :
  folder:string ->
  ?replacing:t ->
  title:string ->
  all_day:bool ->
  starts:Ptime.t ->
  ends:Ptime.t ->
  alert:Ptime.t option ->
  unit ->
  (unit, [> Guitype_haiku.error ]) result
(** Makes an event's file in [folder], made when missing, or changes the one of
    [replacing], renamed when its title changed. A title [folder] has already
    gets a number after it. One that could not be kept is as it was: not there,
    or under its own title. *)

val overlapping : from:Ptime.t -> until:Ptime.t -> string
(** The query of the events any of which is between two instants. *)

val alerting : now:Ptime.t -> string
(** The query of the events whose alert passed within {!lateness}. *)

val lateness : Ptime.span
(** How late an alert is still shown, as at login after its time. *)

val due : now:Ptime.t -> t -> bool
(** Whether its alert is to be shown: it passed, no longer ago than {!lateness},
    and was not shown yet. *)

val set_alerted : t -> (unit, [> Guitype_haiku.error ]) result
(** Keeps on the event's file that its alert was shown. *)

val on : Ptime.date -> t -> bool
(** Whether any of it is on a day. *)

val agenda : from:Ptime.date -> days:int -> t list -> (Ptime.date * t list) list
(** The days with events among [days] of them, each with its events in the order
    they come, those of the whole day first. *)
