(** A month, as six weeks of days, to pick a day from: the arrow keys move a day
    or a week, Page up and Page down a month, Home goes to today. *)

val make :
  today:Ptime.date Guitype.Reactive.accessor ->
  selected:Ptime.date Guitype.Reactive.accessor ->
  ?marks:(Ptime.date -> Guitype.Color.t list) Guitype.Reactive.accessor ->
  ?first_weekday:Ptime.weekday Guitype.Reactive.accessor ->
  on_select:(Ptime.date -> unit) ->
  unit ->
  Guitype.View.t
(** [make ~today ~selected ~on_select ()] shows the month of [selected], and
    calls [on_select] with the day picked. A day shows a dot of each of its
    [marks], three at most. The week starts on [first_weekday], or the system's.
*)

val shift : Ptime.date -> int -> Ptime.date
(** [shift date months] is the same day so many months on, or the month's last
    where it has none. *)

val same : Ptime.date -> Ptime.date -> bool
(** Whether the two are the same day. *)

val days : first_weekday:Ptime.weekday -> Ptime.date -> Ptime.date list
(** The 42 days shown for the month of the date, from the week its first day is
    in. *)
