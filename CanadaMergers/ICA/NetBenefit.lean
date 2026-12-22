import CanadaMergers.Common.Basic
import CanadaMergers.Common.Date
import CanadaMergers.Common.Judgment

/-!
# Investment Canada Act, Part IV — net benefit review timeline and factors

Computed: the s. 12 notice deadline, the s. 15 cultural window, the
s. 17(2)(b) deadline for an application filed after implementation, the end of
the 15 days in s. 18(3), and the deadlines in ss. 21–23, including the
extensions in s. 21(2)–(8) when a national security notice or order
intervenes, and the deemed approval in s. 21(9) and s. 22(4).

The functions that return a deadline give a plain calendar count. If that day is
a Sunday or other holiday, Interpretation Act s. 26 lets the thing be done on the
next day that is not one: see `Date.lastDayS26`. `decision` applies it.

Judgment, taken as input: whether the Minister is satisfied that the
investment is likely to be of net benefit to Canada (s. 21(1)), with the
s. 20 factors listed.
-/

namespace CanadaMergers.ICA.NetBenefit

open CanadaMergers

/-- s. 20: factors to be taken into account, where relevant. -/
def s20Factors : List Factor := [
  ⟨"s. 20(a)", "effect on the level and nature of economic activity in Canada, including employment, resource processing, use of Canadian parts, components and services, and exports"⟩,
  ⟨"s. 20(b)", "degree and significance of participation by Canadians in the Canadian business and in the industry in Canada"⟩,
  ⟨"s. 20(c)", "effect on productivity, industrial efficiency, technological development, product innovation and product variety in Canada, including on intellectual property whose development was funded by the Government of Canada"⟩,
  ⟨"s. 20(d)", "effect on competition within any industry in Canada"⟩,
  ⟨"s. 20(e)", "compatibility with national industrial, economic and cultural policies, taking into account provincial objectives, including the effect on the use and protection of personal information about Canadians"⟩,
  ⟨"s. 20(f)", "contribution to Canada's ability to compete in world markets"⟩
]

/-- s. 15(b): for a notifiable investment in a prescribed cultural activity,
the last day for a Governor in Council order for review and the Director's
notice for review: 45 days after the s. 13(1)(a) certified date. -/
def s15Deadline (s13CertifiedDate : Date) : Date := s13CertifiedDate.addDays 45

/-- s. 12: last day for a notice where the investment is implemented first:
30 days after implementation. -/
def notificationDeadline (implemented : Date) : Date := implemented.addDays 30

/-- s. 17(2)(b): for an indirect acquisition (s. 28(1)(d)(ii)) or after a
hardship notice, last day for the application if implemented first. -/
def postClosingApplicationDeadline (implemented : Date) : Date := implemented.addDays 30

/-- s. 18(3): if the Director sends neither a receipt nor an
incomplete-application notice within 15 days after receiving the application,
it is deemed complete as of the day received. Returns the day after which
that deeming takes hold. -/
def deemedCompleteAfter (received : Date) : Date := received.addDays 15

/-- National security events during a net benefit review (s. 21(2)–(8)). All
dates are optional. A s. 25.2(1) notice counts only if sent before the end of
the 45-day period (s. 21(2), (3)) or, after a s. 22 notice, before the end of
the 30-day period or any further period agreed under s. 22(1) (s. 22(3));
`decisionDeadline` ignores one sent later. With no s. 25.2(1) notice sent in
that time, a s. 25.3(1) order counts only if made before the end of the same
period (s. 21(6)–(8)). It does not check that a notice or order was also within
its own prescribed period (Regulations ss. 2 and 4); see
`NationalSecurity.noticeDeadline` and `NationalSecurity.orderDeadline`. Nor does
it check that a s. 25.3(6) notice or a referral was within the s. 25.3(6) or (7)
period (Regulations ss. 5 and 5.1). -/
structure NSEvents where
  /-- s. 25.2(1) notice sent -/
  notice : Option Date := none
  /-- s. 25.3(1) order made -/
  order : Option Date := none
  /-- s. 25.3(7) extension notice sent (for the s. 25.3(7) prescribed period,
  Regulations s. 5.1). It must be sent within 45 days after the order
  (Regulations s. 5); `nsAdjusted` ignores one sent later. -/
  extensionNotice : Option Date := none
  /-- s. 25.3(7): end of any further period agreed after that notice. Used only
  with an `extensionNotice` sent in time. -/
  extensionAgreedEnd : Option Date := none
  /-- s. 25.3(6)(b) or (c) notice sent. Leave out a s. 25.2(4) notice (no order
  will be made): it does not change these dates. -/
  clearedNotice : Option Date := none
  /-- referral to the Governor in Council under s. 25.3(6)(a) or (7) -/
  referral : Option Date := none
  /-- day the Governor in Council takes a measure under s. 25.4(1) -/
  gicMeasure : Option Date := none
  deriving Repr

structure Timeline where
  /-- s. 18(1) certified date -/
  certified : Date
  /-- s. 22(1): extension notice. It must be sent within the 45 days;
  `decisionDeadline` ignores one sent later. -/
  s22Notice : Option Date := none
  /-- s. 22(1): end of any further period agreed after the s. 22(1) notice. Used
  only with `s22Notice`. -/
  s22AgreedEnd : Option Date := none
  /-- s. 21(2)–(8), including where s. 22(3) applies them: end of any further
  period agreed after a national security notice or order. Used only where one
  of those subsections applies. -/
  nsAgreedEnd : Option Date := none
  ns : NSEvents := {}
  /-- Holidays under Interpretation Act s. 35(1) other than Sundays, for s. 26.
  Used to test whether a s. 22(1), s. 25.2(1) or s. 25.3(7) notice or a
  s. 25.3(1) order was in time, and in `decision`. The date `decisionDeadline`
  returns is still a plain count. -/
  holidays : List Date := []
  deriving Repr

def earlier (a b : Date) : Date := if a.le b then a else b

/-- The last day for the Minister's notice under s. 21(2)–(8), with the
provision: 30 days after the event or period end that the subsection names.
`none` when there is no s. 25.2(1) notice and no s. 25.3(1) order. An agreed
further period is handled in `decisionDeadline`. -/
def nsAdjusted (ns : NSEvents) (holidays : List Date := []) : Option (String × Date) :=
  match ns.order with
  | some o =>
    match ns.clearedNotice with
    | some c => some ("s. 21(4) or (7)", c.addDays 30)
    | none =>
      match ns.referral with
      | some r =>
        let gicEnd := r.addDays 20                                   -- Regs s. 6
        let first := match ns.gicMeasure with
          | some g => earlier g gicEnd
          | none => gicEnd
        some ("s. 21(5) or (8)", first.addDays 30)
      | none =>
        -- s. 25.3(7): the extension notice must be sent within the s. 25.3(6)
        -- period. A later one, or an agreed period without one, extends nothing.
        let day45 := o.addDays 45                                    -- Regs s. 5
        let extInTime := ns.extensionNotice.any (fun e => e.le (day45.lastDayS26 holidays))
        let periodEnd := match (if extInTime then ns.extensionNotice else none), ns.extensionAgreedEnd with
          | some _, some a => a                                      -- s. 25.3(7) agreed
          | some e, none => e.addDays 45                             -- Regs s. 5.1
          | none, _ => day45
        some ("s. 21(3) or (6)", periodEnd.addDays 30)
  | none =>
    match ns.notice with
    | some n => some ("s. 21(2)", (n.addDays 45).addDays 30)        -- Regs s. 4(a)
    | none => none

/-- The last day for the Minister's s. 21(1) or s. 22(2) notice. If no notice is
sent by then, the Minister is deemed satisfied (s. 21(9), s. 22(4)), unless a
s. 23(1) notice has been sent. Returns the provision and the date. -/
def decisionDeadline (t : Timeline) : String × Date :=
  -- The period before any national security extension. s. 22(3) puts the s. 22
  -- period, as extended by agreement, in place of the 45 days in s. 21(2)–(8).
  -- s. 22(1): the extension notice must be sent within the 45 days. A later one
  -- extends nothing (s. 21(9)).
  let day45 := t.certified.addDays 45
  let s22InTime := t.s22Notice.any (fun n => n.le (day45.lastDayS26 t.holidays))
  let window : String × Date := match (if s22InTime then t.s22Notice else none), t.s22AgreedEnd with
    | some _, some a => ("s. 22(1), agreed further period", a)
    | some n, none => ("s. 22(1)", n.addDays 30)
    | none, _ => ("s. 21(1)", day45)
  -- s. 21(2)–(5) need the s. 25.2(1) notice before the end of that period;
  -- s. 21(6)–(8) need the s. 25.3(1) order before the end of it.
  let windowEnd : Date := window.2.lastDayS26 t.holidays
  let nsInTime := t.ns.notice.any (·.le windowEnd) || t.ns.order.any (·.le windowEnd)
  match (if nsInTime then nsAdjusted t.ns t.holidays else none) with
  | some r =>
    match t.nsAgreedEnd with
    | some a => ("s. 21(2)–(8), agreed further period", a)
    | none =>
      -- Those subsections also let the period run to "the end of any further
      -- period that the Minister and the applicant agree on". A period already
      -- agreed under s. 22(1) that ends later is treated as one, so it is not cut
      -- short. With no agreed period the date is used as written, even if it falls
      -- before the 45 or 30 days end (for example, where the s. 25.2(1) notice was
      -- sent well before the certified date).
      match (if s22InTime then t.s22AgreedEnd else none) with
      | some a => if r.2.lt a then window else r
      | none => r
  | none => window

/-- s. 23(1): after a notice that the Minister is not satisfied, 30 days to
make representations and submit undertakings (or an agreed further period). -/
def representationsDeadline (s23Notice : Date) (agreed : Option Date := none) : Date :=
  match agreed with
  | some a => a
  | none => s23Notice.addDays 30

/-- Outcome of the review, given the decision inputs. -/
inductive Decision where
  /-- s. 21(1), s. 22(2), s. 23(3)(a): satisfied -/
  | satisfied
  /-- s. 21(9), s. 22(4): deemed satisfied -/
  | deemedSatisfied
  /-- s. 23(3)(b): confirmed not satisfied; s. 24: do not implement or divest -/
  | notSatisfied
  /-- review not finished -/
  | pending
  deriving Repr, DecidableEq, BEq

structure DecisionInput where
  timeline : Timeline
  /-- the day as at which you are asking -/
  asOf : Date
  /-- Minister's satisfaction notice under s. 21(1) or s. 22(2). It counts only
  if sent by `asOf` and within the period. After the period, unless a s. 23(1)
  notice was sent, the Minister is already deemed satisfied, and a later notice
  only says so (s. 21(9), s. 22(4)). Enter a s. 23(3)(a) notice in `s23Result`. -/
  satisfiedNotice : Option Date := none
  /-- s. 23(1) notice that the Minister is not satisfied. The code assumes it was
  sent within the s. 21 or s. 22 period and does not check its date against the
  deadline. One dated after `asOf` is ignored. -/
  s23Notice : Option Date := none
  /-- the s. 23(3) result once given: true for (a), false for (b) -/
  s23Result : Option Bool := none
  deriving Repr

def decision (i : DecisionInput) : Decision :=
  -- Interpretation Act s. 26: a notice due on a Sunday or other holiday may be sent
  -- on the next day that is not one, so deemed approval waits for that day to pass.
  let deadline : Date := (decisionDeadline i.timeline).2
  let lastDay := deadline.lastDayS26 i.timeline.holidays
  if i.satisfiedNotice.any (fun n => n.le i.asOf && n.le lastDay) then .satisfied
  else if i.s23Notice.any (fun n => n.le i.asOf) then
    match i.s23Result with
    | some true => .satisfied
    | some false => .notSatisfied
    | none => .pending
  else if lastDay.lt i.asOf then .deemedSatisfied
  else .pending

end CanadaMergers.ICA.NetBenefit
