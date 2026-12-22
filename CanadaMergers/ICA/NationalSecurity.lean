import CanadaMergers.Common.Basic
import CanadaMergers.Common.Date
import CanadaMergers.Common.Judgment

/-!
# Investment Canada Act, Part IV.1 — national security review

Act ss. 25.1–25.4 (current to 2026-12-07) and the National Security Review of
Investments Regulations (SOR/2009-271, current to 2026-11-29).

Computed: the prescribed periods (Regulations ss. 2–6) and whether an
investment can be implemented (s. 25.2(2), s. 25.3(3)). The dates are plain
calendar counts; `Date.lastDayS26` applies Interpretation Act s. 26.

Judgment, taken as input: whether the Minister has reasonable grounds to
believe the investment could be injurious to national security (s. 25.2(1)),
whether the Minister considers that it could be (s. 25.3(1)), and whether it
would be (s. 25.3(6)). The Act lists no factors for these tests. Published
government guidelines are policy, not law, and are not modelled.

Two drafting points in the Regulations, noted rather than resolved:
- s. 3 refers to "paragraph 25.2(4)(a)"; s. 25.2(4) currently has no
  paragraphs. The period in s. 3 is applied here to s. 25.2(4).
- s. 5 refers to the order under s. 25.3(1) "made by the Governor in Council";
  s. 25.3(1) now has the Minister make the order. The period is counted from
  the day the order is made.
-/

namespace CanadaMergers.ICA.NationalSecurity

open CanadaMergers

/-- s. 25.1: the investment's route into Part IV.1, which sets the end of the
periods in Regulations ss. 2 and 4(b). Each of those periods begins on the day
the investment first comes to the Minister's attention. -/
inductive Route where
  /-- s. 11 investment (notified): s. 13(1) certified date. Use this too for a
  cultural investment ordered reviewed under s. 15, which is still an investment
  referred to in s. 11. -/
  | notified (certifiedDate : Date)
  /-- s. 14 investment (reviewable): s. 18(1) certified date -/
  | reviewed (certifiedDate : Date)
  /-- s. 25.1(c) investment: date the Schedule information was received, as
  certified by the Minister (if any), and the implementation date (if any) -/
  | partIV1Only (infoCertified : Option Date) (implemented : Option Date)
  deriving Repr

/-- Regulations s. 2: last day for a notice under s. 25.2(1). `none` where the
period has no end yet (a s. 25.1(c) investment with neither date). -/
def noticeDeadline : Route → Option Date
  | .notified c => some (c.addDays 45)                       -- s. 2(a)
  | .reviewed c => some (c.addDays 45)                       -- s. 2(b)
  | .partIV1Only info impl =>                                -- s. 2(c)
    match info, impl with
    | some i, some m => some ((i.addDays 45).earlier (m.addYears 5))
    | some i, none => some (i.addDays 45)
    | none, some m => some (m.addYears 5)
    | none, none => none

/-- Regulations s. 4: last day for an order under s. 25.3(1). If a s. 25.2(1)
notice was sent, 45 days after it was sent (s. 4(a)); otherwise the same end
as in s. 2 (s. 4(b)). A s. 25.2(1) notice has to be sent within the s. 2 period,
so one sent later changes nothing. `holidays` are for Interpretation Act s. 26. -/
def orderDeadline (r : Route) (noticeSent : Option Date) (holidays : List Date := []) : Option Date :=
  let inTime (n : Date) : Bool := match noticeDeadline r with
    | some last => n.le (last.lastDayS26 holidays)
    | none => true
  match noticeSent with
  | some n => if inTime n then some (n.addDays 45) else noticeDeadline r
  | none => noticeDeadline r

/-- Regulations s. 3: the period for a s. 25.2(4) notice (no order) begins when
the s. 4 period expires and ends five days later. Returns (start, end). -/
def noOrderNoticeWindow (r : Route) (noticeSent : Option Date) (holidays : List Date := []) :
    Option (Date × Date) :=
  (orderDeadline r noticeSent holidays).map (fun e => (e, e.addDays 5))

/-- Regulations s. 5: ministerial action under s. 25.3(6) within 45 days after
the order for further review is made. -/
def actionDeadline (orderMade : Date) : Date := orderMade.addDays 45

/-- Regulations s. 5.1: if the Minister sends an extension notice under
s. 25.3(7), the period ends 45 days after that notice is sent (or a further
period the Minister and the non-Canadian agree on). -/
def extendedActionDeadline (extensionNoticeSent : Date) (agreed : Option Date := none) : Date :=
  match agreed with
  | some a => a
  | none => extensionNoticeSent.addDays 45

/-- Regulations s. 6: Governor in Council order under s. 25.4(1) within 20 days
after the referral. -/
def gicOrderDeadline (referred : Date) : Date := referred.addDays 20

/-- Where the review stands, for s. 25.2(2) and s. 25.3(3), for an investment not
yet implemented. The bar starts when the non-Canadian receives the notice, not
when it is sent. -/
inductive Stage where
  | noNotice
  /-- s. 25.2(1) notice received -/
  | noticeReceived
  /-- s. 25.3(2) notice of a s. 25.3(1) order received -/
  | orderNoticeReceived
  | referredToGIC
  /-- s. 25.2(4) notice: consideration complete, no order -/
  | cleared
  /-- s. 25.3(6)(b) or (c) notice: consideration complete -/
  | clearedAfterReview
  /-- s. 25.4(1)(b): order authorizing implementation on terms -/
  | authorizedByGIC
  /-- s. 25.4(1)(a) or (c): order not to implement, or to divest -/
  | blockedByGIC
  deriving Repr, DecidableEq, BEq

/-- s. 25.2(2): once a s. 25.2(1) notice is received, a proposed investment may
not be implemented until a s. 25.2(4) notice, a s. 25.3(6)(b) or (c) notice, or a
s. 25.4 order authorizing it is received. s. 25.3(3): the same (without the
s. 25.2(4) notice) once the notice of a s. 25.3(1) order is received. -/
def mayImplement : Stage → Bool
  | .noNotice => true
  | .cleared => true
  | .clearedAfterReview => true
  | .authorizedByGIC => true
  | _ => false

end CanadaMergers.ICA.NationalSecurity
