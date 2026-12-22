import CanadaMergers.Common.Basic
import CanadaMergers.Common.Date

/-!
# Competition Act, Part IX — time, receipt and the waiting period

Sources: Competition Act ss. 108(3)–(4), 114(2), 114(3), 123
(source/competition-act-part-IX.md).

What is taken from the source text:
- s. 108(3): in Part IX, Saturday is also a holiday; if Christmas Day falls on
  a Saturday or Sunday, the following Monday and Tuesday are holidays; if
  another holiday falls on a Saturday or Sunday, the following Monday is a
  holiday.
- s. 108(4): anything submitted after 5:00 p.m. Eastern Time is deemed
  received on the next day that is not a holiday.
- s. 114(2): a supplementary information request (SIR) may be sent within 30
  days after the prescribed information is received.
- s. 123(1)–(2): the transaction may not be completed before the end of 30
  days after receipt of the s. 114(1) information, or, if an SIR was sent in
  that time, 30 days after receipt of the SIR information; the Commissioner
  may end the wait early with a no-action notice.

INTERPRETATION ACT. s. 108(3) says periods are calculated "in accordance
with sections 26 to 30 of the Interpretation Act". Those sections were
checked on Justice Laws on 2026-12-11 (Act current to 2026-11-29) but are not
copied in source/. In summary:
- s. 35(1) makes Sunday a holiday; the other s. 35(1) holidays are supplied
  by you in `Calendar.holidays`;
- s. 26: a time limit that ends on a holiday runs to the next day that is not
  a holiday;
- s. 27(5): in "within N days after" a day, that day is not counted; s. 27(1):
  "at least N days" between two events counts clear days (neither event day).
Every result shows the unadjusted date too.
-/

namespace CanadaMergers.CompetitionAct.Waiting

open CanadaMergers

/-- Holidays under Interpretation Act s. 35(1) other than Sundays, entered by
you for the years in question. As of 2026-12-11, s. 35(1) lists New
Year's Day, Good Friday, Easter Monday, Christmas Day, the Sovereign's
birthday as fixed by proclamation (Victoria Day), Victoria Day, Canada Day,
Labour Day, the National Day for Truth and Reconciliation (September 30),
Remembrance Day, and days proclaimed as days of general prayer, mourning,
public rejoicing or thanksgiving (Thanksgiving Day), plus some provincial and
municipal days. Boxing Day is not on the federal list, and s. 108(3)(b)
already makes the Monday and Tuesday after a weekend Christmas holidays.
Check the current s. 35(1) before entering the list.

Enter each holiday on its own date even if that is a Saturday or Sunday: the code
adds the extra Monday under s. 108(3)(c). Provincial and municipal days are
holidays only "in" that province or municipality (s. 35(1)(a), (b)). Neither Act
says which place counts for a filing, so whether to list them is your call. -/
structure Calendar where
  holidays : List Date := []
  deriving Repr

/-- s. 108(3)(b): the Monday and Tuesday after a Christmas Day that falls on
a Saturday or Sunday. -/
def christmasExtra (x : Date) : Bool :=
  let xmas : Date := ⟨x.y, 12, 25⟩
  if xmas.isSaturday then x == (⟨x.y, 12, 27⟩ : Date) || x == (⟨x.y, 12, 28⟩ : Date)
  else if xmas.isSunday then x == (⟨x.y, 12, 26⟩ : Date) || x == (⟨x.y, 12, 27⟩ : Date)
  else false

/-- s. 108(3)(c): the Monday after another holiday that falls on a Saturday
or Sunday. -/
def mondayAfterWeekendHoliday (c : Calendar) (x : Date) : Bool :=
  x.weekday == 1 &&
    (c.holidays.contains (x.subDays 1) || c.holidays.contains (x.subDays 2))

/-- A holiday for Part IX: Sunday (Interpretation Act s. 35(1)), a listed holiday,
Saturday (s. 108(3)(a)), and the extra days in s. 108(3)(b)–(c). -/
def isHoliday (c : Calendar) (x : Date) : Bool :=
  x.isSunday || x.isSaturday || c.holidays.contains x || christmasExtra x ||
    mondayAfterWeekendHoliday c x

/-- The first day on or after `x` that is not a holiday. -/
def onOrAfterNonHoliday (c : Calendar) : Nat → Date → Date
  | 0, x => x
  | fuel + 1, x => if isHoliday c x then onOrAfterNonHoliday c fuel (x.addDays 1) else x

def firstNonHolidayFrom (c : Calendar) (x : Date) : Date := onOrAfterNonHoliday c 30 x

/-- s. 108(4): the day a submission is deemed received. After 5:00 p.m.
Eastern Time it is the next day that is not a holiday. -/
def deemedReceipt (c : Calendar) (submitted : Date) (after5pmET : Bool) : Date :=
  if after5pmET then firstNonHolidayFrom c (submitted.addDays 1) else submitted

/-- "N days after the day on which ...": the day of the event is excluded, so
the period ends at the end of day `event + N`. Returned unadjusted. -/
def daysAfter (event : Date) (n : Nat) : Date := event.addDays n

structure Inputs where
  /-- day the s. 114(1) information was received (apply `deemedReceipt` first). If
  more than one person has to supply it, use the day the last of it was received.
  For an unsolicited or hostile bid, leave out the target's information
  (s. 123(3)). -/
  infoReceived : Date
  /-- day an SIR under s. 114(2) was sent, if any -/
  sirSent : Option Date := none
  /-- day the s. 114(2) information was received, if it has been (apply
  `deemedReceipt` first: s. 108(4) covers anything submitted). The same two
  points apply: the last of it counts, and a hostile target's is left out. -/
  sirInfoReceived : Option Date := none
  /-- day of a no-action notice under s. 123(2), if any -/
  noActionNotice : Option Date := none
  deriving Repr

structure Result where
  /-- s. 114(2): last day on which an SIR may be sent (unadjusted, adjusted) -/
  sirDeadline : Date
  sirDeadlineAdjusted : Date
  /-- whether the SIR given was sent in time -/
  sirTimely : Bool
  /-- s. 123(1): the waiting period ends at the end of this day (`none`
  while SIR information is outstanding) -/
  periodEnds : Option Date
  periodEndsAdjusted : Option Date
  /-- earliest day the transaction may be completed: the day after the period
  ends, or the no-action notice day if earlier (s. 123(2)) -/
  earliestCompletion : Option Date
  deriving Repr

def compute (c : Calendar) (i : Inputs) : Result :=
  let sirDl := daysAfter i.infoReceived 30
  let sirDlAdj := firstNonHolidayFrom c sirDl
  let sirTimely := match i.sirSent with
    | some s => s.le sirDlAdj && i.infoReceived.le s
    | none => false
  let ends : Option Date :=
    if sirTimely then i.sirInfoReceived.map (fun r => daysAfter r 30)
    else some (daysAfter i.infoReceived 30)
  let endsAdj := ends.map (firstNonHolidayFrom c)
  let byLapse := endsAdj.map (fun e => e.addDays 1)
  let earliest : Option Date :=
    match i.noActionNotice, byLapse with
    | some n, some e => some (if n.lt e then n else e)
    | some n, none => some n
    | none, e => e
  { sirDeadline := sirDl, sirDeadlineAdjusted := sirDlAdj, sirTimely := sirTimely,
    periodEnds := ends, periodEndsAdjusted := endsAdj, earliestCompletion := earliest }

/-- s. 114(3), 123(3): for an unsolicited or hostile take-over bid, the target
must supply its information within 10 days after the Commissioner notifies it,
and the waiting period runs without reference to the day the target's
information is received. Returns the target's deadline. -/
def hostileTargetDeadline (notifiedOn : Date) : Date := daysAfter notifiedOn 10

/-- The same deadline adjusted under s. 108(3) (Saturdays and holidays). -/
def hostileTargetDeadlineAdjusted (c : Calendar) (notifiedOn : Date) : Date :=
  firstNonHolidayFrom c (hostileTargetDeadline notifiedOn)

end CanadaMergers.CompetitionAct.Waiting
