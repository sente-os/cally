(** The computer Cally runs on: all it reads of it and does to it, so that the
    calendar can be tested with another. *)

module R = Guitype.Reactive
module Haiku = Guitype_haiku
module Event = Events.Event

type clock = {
  now : unit -> Ptime.t;
  zone : unit -> Ptime.tz_offset_s option;  (** How far the zone is from UTC. *)
}

type events = {
  folder : string;  (** It holds a folder for each calendar. *)
  matching : ?limit:int -> string option R.accessor -> string list R.accessor;
      (** {!Haiku.Query.live}, on the volume [folder] is on. *)
  read : string -> Event.t option;
  save :
    folder:string ->
    ?replacing:Event.t ->
    title:string ->
    all_day:bool ->
    starts:Ptime.t ->
    ends:Ptime.t ->
    alert:Ptime.t option ->
    unit ->
    (unit, Haiku.error) result;
  set_alerted : Event.t -> (unit, Haiku.error) result;
  trash : string -> (unit, Haiku.error) result;
  install : unit -> (unit, Haiku.error) result;
      (** Puts events' file type in the system. *)
}
(** The person's events: {!Event}'s own, of files. *)

type deskbar = {
  add : unit -> (unit, Haiku.error) result;
      (** Puts Cally's item in the tray, unless it is there. *)
  remove : unit -> (unit, Haiku.error) result;
  frame : unit -> Guitype.Drawing.rect;  (** Where Deskbar is on the screen. *)
}

type asked = {
  on_tray : (Guitype.Drawing.rect -> unit) -> unit;
      (** {!Guitype.App.on_tray}. *)
  on_reopen : (unit -> unit) -> unit;  (** {!Guitype.App.on_reopen}. *)
  on_settings : (unit -> unit) -> unit;  (** {!Guitype.App.on_settings}. *)
  on_open : (string list -> unit) -> unit;  (** {!Guitype.App.on_open}. *)
  on_quit : (unit -> unit) -> unit;  (** {!Guitype.App.on_quit}. *)
  quit : unit -> unit;  (** {!Guitype.App.quit}. *)
}
(** What the system asks of the program. *)

type t = {
  clock : clock;
  events : events;
  deskbar : deskbar;
  asked : asked;
  notify :
    id:string ->
    title:string ->
    opens:string ->
    string ->
    (unit, Guitype.Notification.error) result;
      (** {!Guitype.Notification.show}. *)
  setting :
    string ->
    default:string ->
    string R.accessor * (string -> (unit, Guitype.Setting.error) result);
      (** {!Guitype.Setting.text}. *)
}
