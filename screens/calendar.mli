(** Cally's popover, under its item in Deskbar's tray: the month, and under it
    the events to come, one being written, or the settings. *)

val make :
  hidden:bool -> mono_clock:_ Eio.Time.Mono.t -> Computer.t -> unit -> unit
(** Puts Cally in Deskbar, shows the alerts as they are due, and opens the
    popover, or waits for a click if [hidden].

    @raise Invalid_argument outside {!Guitype.App.run}. *)

(** {1 Its parts, as a test shows them alone} *)

type settings

val settings : Computer.t -> settings
(** What the person chose, as the computer keeps it. *)

val form :
  Computer.t ->
  settings:settings ->
  event:Events.Event.t option ->
  today:Ptime.date Guitype.Reactive.accessor ->
  selected:Ptime.date Guitype.Reactive.accessor ->
  on_change:(unit -> unit) ->
  finish:(unit -> unit) ->
  Guitype.View.t
(** An event's title, times and alert, or a new one's, on the day [selected].
    [on_change] is called as a person changes any of it, and [finish] once it is
    saved, deleted or left as it was. *)
