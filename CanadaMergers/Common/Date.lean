import CanadaMergers.Common.Basic

/-!
# Calendar dates

A proleptic Gregorian calendar date with conversion to and from a day count,
so that statutory periods ("30 days after the day on which ...") can be
computed exactly. The conversion uses the standard civil-from-days
algorithm. The month and year helpers (`subMonths`, `addYears`) follow
Interpretation Act ss. 28 and 37(1), and `lastDayS26` follows s. 26.
-/

namespace CanadaMergers

structure Date where
  y : Nat
  m : Nat
  d : Nat
  deriving Repr, DecidableEq, BEq

namespace Date

private def pad2 (n : Nat) : String :=
  if n < 10 then "0" ++ toString n else toString n

instance : ToString Date := ⟨fun x => s!"{x.y}-{pad2 x.m}-{pad2 x.d}"⟩

/-- Days since 0000-03-01 (proleptic Gregorian). Requires `y ≥ 1`. -/
def toDays (x : Date) : Nat :=
  let y' := if x.m ≤ 2 then x.y - 1 else x.y
  let era := y' / 400
  let yoe := y' % 400
  let mp := (x.m + 9) % 12
  let doy := (153 * mp + 2) / 5 + x.d - 1
  let doe := yoe * 365 + yoe / 4 - yoe / 100 + doy
  era * 146097 + doe

/-- Inverse of `toDays`. -/
def ofDays (z : Nat) : Date :=
  let era := z / 146097
  let doe := z % 146097
  let yoe := (doe - doe / 1460 + doe / 36524 - doe / 146096) / 365
  let y := yoe + era * 400
  let doy := doe - (365 * yoe + yoe / 4 - yoe / 100)
  let mp := (5 * doy + 2) / 153
  let d := doy - (153 * mp + 2) / 5 + 1
  let m := if mp < 10 then mp + 3 else mp - 9
  let y := if m ≤ 2 then y + 1 else y
  ⟨y, m, d⟩

def addDays (x : Date) (n : Nat) : Date := ofDays (x.toDays + n)

def subDays (x : Date) (n : Nat) : Date := ofDays (x.toDays - n)

def daysInMonth (y m : Nat) : Nat :=
  if m == 2 then (if y % 4 == 0 && (y % 100 != 0 || y % 400 == 0) then 29 else 28)
  else if m == 4 || m == 6 || m == 9 || m == 11 then 30 else 31

/-- The same day `n` months earlier or, if that month has no such day, its last
day (Interpretation Act s. 28(c)). -/
def subMonths (x : Date) (n : Nat) : Date :=
  let total := x.y * 12 + (x.m - 1) - n
  let y := total / 12
  let m := total % 12 + 1
  let d := if x.d > daysInMonth y m then daysInMonth y m else x.d
  ⟨y, m, d⟩

/-- Day of the week: 0 = Sunday, 1 = Monday, ..., 6 = Saturday. -/
def weekday (x : Date) : Nat := (x.toDays + 3) % 7

def isSaturday (x : Date) : Bool := x.weekday == 6
def isSunday (x : Date) : Bool := x.weekday == 0

def le (a b : Date) : Bool := a.toDays ≤ b.toDays
def lt (a b : Date) : Bool := a.toDays < b.toDays

def isLeap (y : Nat) : Bool := y % 4 == 0 && (y % 100 != 0 || y % 400 == 0)

/-- The same calendar day `n` years later. A 29 February start moves to
28 February in a non-leap year: a year is twelve consecutive months
(Interpretation Act s. 37(1)), and where the last month has no day of the same
number the period ends on its last day (s. 28(c)). -/
def addYears (x : Date) (n : Nat) : Date :=
  let y := x.y + n
  if x.m == 2 && x.d == 29 && !isLeap y then ⟨y, 2, 28⟩ else ⟨y, x.m, x.d⟩

/-- Number of days from `a` to `b` (0 if `b` is before `a`). -/
def daysBetween (a b : Date) : Nat := b.toDays - a.toDays

/-- The first day on or after `x` that is not a Sunday or a listed holiday
(`fuel` bounds the search). -/
def nextNonHoliday (holidays : List Date) : Nat → Date → Date
  | 0, x => x
  | fuel + 1, x =>
    if x.isSunday || holidays.contains x then nextNonHoliday holidays fuel (x.addDays 1) else x

/-- Interpretation Act s. 26: where a time limit ends on a holiday, the thing may
be done on the next day that is not a holiday. `x` is the last day by plain
count. Sunday is a holiday (s. 35(1)); list the others yourself. Saturday is not
one. Competition Act s. 108(3) makes it one for Part IX only, so use
`Waiting.firstNonHolidayFrom` there. -/
def lastDayS26 (x : Date) (holidays : List Date := []) : Date :=
  nextNonHoliday holidays 30 x

end Date

end CanadaMergers
