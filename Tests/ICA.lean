import CanadaMergers.ICA.Review
import CanadaMergers.ICA.Valuation
import CanadaMergers.ICA.NetBenefit
import CanadaMergers.ICA.NationalSecurity

/-! Worked examples for the Investment Canada Act, using the 2026 amounts
(Canada Gazette, Part I, January 24, 2026). -/

namespace Tests.ICA

open CanadaMergers
open CanadaMergers.ICA

def y2026 : AnnualAmounts := { wto := 1452 * million, wtoSOE := 578 * million, tradeAgreement := 2179 * million }
example : (annualAmounts 2026).map (·.tradeAgreement) = some (2179 * million) := by decide +kernel

def isOutcome (r : Result) (o : Outcome) : Bool := r.outcome == o

/-- A US private-sector buyer (trade agreement investor and WTO investor)
directly acquiring a Canadian company. -/
def usInvestor : InvestorProfile := { wto := true, tradeAgreement := true }

def usDirect (ev : CAD) : Case :=
  { investor := usInvestor, investment := .acquireControl .a, values := { assetValue := 400 * million, enterpriseValue := some ev } }

-- $1.0 billion enterprise value: under $2.179 billion, notifiable only.
example : isOutcome (check (usDirect (1000 * million)) y2026) .notifiable = true := by decide +kernel
-- $2.5 billion: reviewable under s. 14.11(1), and cannot close first (s. 16(1)).
example : isOutcome (check (usDirect (2500 * million)) y2026) .reviewable = true := by decide +kernel
example : (check (usDirect (2500 * million)) y2026).preClosingBar = true := by decide +kernel
-- Exactly at the amount is reviewable ("equal to or greater than").
example : isOutcome (check (usDirect (2179 * million)) y2026) .reviewable = true := by decide +kernel

/-- A WTO investor that is not a trade agreement investor. -/
def wtoOnly (ev : CAD) : Case :=
  { investor := { wto := true }, investment := .acquireControl .a, values := { assetValue := 400 * million, enterpriseValue := some ev } }
example : isOutcome (check (wtoOnly (1500 * million)) y2026) .reviewable = true := by decide +kernel
example : isOutcome (check (wtoOnly (1400 * million)) y2026) .notifiable = true := by decide +kernel

/-- A WTO state-owned enterprise: asset value test at $578 million
(s. 14.1(1.1)), whatever the enterprise value. -/
def soe (assets : CAD) : Case :=
  { investor := { wto := true, tradeAgreement := true, soe := true }, investment := .acquireControl .a, values := { assetValue := assets, enterpriseValue := some (100 * million) } }
example : isOutcome (check (soe (600 * million)) y2026) .reviewable = true := by decide +kernel
example : isOutcome (check (soe (500 * million)) y2026) .notifiable = true := by decide +kernel

/-- A direct acquisition of a cultural business: the $5 million asset test
applies whichever kind of non-Canadian the investor is (ss. 14.1(5), 14.11(5),
14(3)). -/
def cultural (assets : CAD) : Case :=
  { investor := usInvestor, investment := .acquireControl .a, target := { culturalBusiness := true, prescribedCulturalActivity := true }, values := { assetValue := assets, enterpriseValue := some (10 * million) } }
example : isOutcome (check (cultural (6 * million)) y2026) .reviewable = true := by decide +kernel
example : isOutcome (check (cultural (4 * million)) y2026) .notifiable = true := by decide +kernel
-- Below the limit it is notifiable, and s. 15 may still bring it into review.
example : (check (cultural (4 * million)) y2026).s15Possible = true := by decide +kernel
-- Realization of security (s. 10(1.1)): Part IV, including s. 15, does not
-- apply, but the notice under Part III is still required.
example : (check { cultural (6 * million) with s10_1_1 := true } y2026).s15Possible = false := by decide +kernel
example : isOutcome (check { cultural (6 * million) with s10_1_1 := true } y2026) .notifiable = true := by decide +kernel
-- s. 10(2)(b) and (e) repeat s. 10(1)(e) and (j) with an added condition, so the
-- flag alone means the whole Act does not apply.
example : isOutcome (check { usDirect (2500 * million) with s10_2 := true } y2026) .exempt = true := by decide +kernel
example : (check { usDirect (2500 * million) with s10_2 := true } y2026).preClosingBar = false := by decide +kernel
example : (check { usDirect (2500 * million) with s10_2 := true } y2026).partIV1Applies = false := by decide +kernel
-- A Schedule IV activity is also a cultural business (s. 14.1(6)(a)–(d)), so that
-- flag alone brings in the $5M limit (ss. 14(3), 14.1(5), 14.11(5)).
def scheduleIVOnly : Case := { investor := { wto := true, tradeAgreement := true }, investment := .acquireControl .a, target := { prescribedCulturalActivity := true }, values := { assetValue := 400 * million, enterpriseValue := some (1000 * million) } }
example : isOutcome (check scheduleIVOnly y2026) .reviewable = true := by decide +kernel
example : (check scheduleIVOnly y2026).preClosingBar = true := by decide +kernel
-- A year with no amounts: Part IV.1 still does not apply to a Crown business
-- (s. 10(2)(c)) or to a Canadian investor (s. 25.1).
example : (checkForYear { usDirect (1000 * million) with s10 := { f_crown := true } } 2027).partIV1Applies = false := by decide +kernel
example : (checkForYear { usDirect (1000 * million) with investor := { canadian := true } } 2027).partIV1Applies = false := by decide +kernel
example : (checkForYear (usDirect (1000 * million)) 2027).partIV1Applies = true := by decide +kernel
-- A year with no amounts still gets an answer where no annual amount is used.
example : isOutcome (checkForYear { usDirect (1000 * million) with investor := { canadian := true } } 2027) .notApplicable = true := by decide +kernel
example : isOutcome (checkForYear (cultural (6 * million)) 2027) .reviewable = true := by decide +kernel
example : isOutcome (checkForYear (cultural (4 * million)) 2027) .notifiable = true := by decide +kernel
-- A non-WTO buyer: s. 14(3) applies, unless the business is now controlled by a
-- WTO investor, when s. 14.1(1) applies.
def nonWTOBuyer (fromWTO : Bool) : Case :=
  { investor := {}, investment := .acquireControl .a, target := { controlledByWTOInvestor := fromWTO }, values := { assetValue := 400 * million, enterpriseValue := some (500 * million) } }
example : isOutcome (check (nonWTOBuyer false) y2026) .reviewable = true := by decide +kernel
example : isOutcome (check (nonWTOBuyer true) y2026) .notifiable = true := by decide +kernel

/-- Indirect acquisition (s. 28(1)(d)(ii)) by a WTO investor: not reviewable
(s. 14.1(4)); notifiable. -/
def indirect (inv : InvestorProfile) (canadian all : CAD) : Case :=
  { investor := inv, investment := .acquireControl .dII, values := { assetValue := canadian, canadianAssets := some canadian, allAssets := some all } }
example : isOutcome (check (indirect usInvestor (60 * million) (600 * million)) y2026) .notifiable = true := by decide +kernel

/-- Indirect acquisition by an investor that is neither WTO nor trade
agreement, with Canadian assets $60 million out of $600 million (s. 14(2) not
met): reviewable at $50 million (s. 14(4)), and may close first
(s. 16(2)(b)); application within 30 days after (s. 17(2)(b)). -/
def nonWTO : InvestorProfile := {}
example : isOutcome (check (indirect nonWTO (60 * million) (600 * million)) y2026) .reviewable = true := by decide +kernel
example : (check (indirect nonWTO (60 * million) (600 * million)) y2026).preClosingBar = false := by decide +kernel
example : isOutcome (check (indirect nonWTO (40 * million) (600 * million)) y2026) .notifiable = true := by decide +kernel
-- Canadian assets more than half of the total (s. 14(2) met): $5 million test.
example : isOutcome (check (indirect nonWTO (40 * million) (60 * million)) y2026) .reviewable = true := by decide +kernel

/-- A Canadian acquirer: the Act's notification and review rules do not
apply. -/
example : isOutcome (check { investor := { canadian := true }, investment := .acquireControl .a } y2026) .notApplicable = true := by decide +kernel

/-- s. 10(1)(e): reorganization with ultimate control unchanged. Part IV.1 can
still apply. -/
def reorg : Case := { usDirect (2500 * million) with s10 := { e_reorganization := true } }
example : isOutcome (check reorg y2026) .exempt = true := by decide +kernel
example : (check reorg y2026).partIV1Applies = true := by decide +kernel

/-- Establishing a new Canadian business: notifiable (s. 11(a)). -/
example : isOutcome (check { investor := usInvestor, investment := .establishNew } y2026) .notifiable = true := by decide +kernel

/-- A minority investment: Part IV.1 only (s. 25.1(c)). -/
example : isOutcome (check { investor := usInvestor, investment := .otherPartIV1Only } y2026) .partIV1Only = true := by decide +kernel

/-- No confirmed amounts for 2023 in this library. -/
def needsInput (r : Result) : Bool :=
  match r.outcome with
  | .needsInput _ => true
  | _ => false
example : needsInput (checkForYear (usDirect (1000 * million)) 2023) = true := by decide +kernel
example : isOutcome (checkForYear (usDirect (1000 * million)) 2026) .notifiable = true := by decide +kernel

/-! ## Acquisition of control (s. 28(3)) -/

example : acquiresControl .corporation (Share.pct 51) = .met := by decide +kernel
example : acquiresControl .corporation (Share.pct 40) = .met := by decide +kernel                 -- presumed
example : acquiresControl .corporation (Share.pct 40) .met = .notMet := by decide +kernel         -- rebutted
example : acquiresControl .corporation (Share.pct 25) = .notMet := by decide +kernel              -- deemed not
example : acquiresControl .limitedPartnership (Share.pct 40) = .notMet := by decide +kernel
example : acquiresControl .corporation ⟨1, 3⟩ = .met := by decide +kernel                        -- exactly one-third
example : acquiresControl .corporation (Share.pct 25) .undetermined (some true) = .met := by decide +kernel  -- s. 28(6.1)

example : mannerOf {} = some .a := by decide +kernel
example : mannerOf { acquiredEntityIncorporatedInCanada := false, acquiresForeignParentCorporation := true, acquiredEntityCarriesOnBusiness := false } = some .dII := by decide +kernel
example : mannerOf { assetDeal := true, allOrSubstantiallyAll := .met } = some .c := by decide +kernel
-- A corporation incorporated outside Canada that carries on the business
-- itself (a branch): none of the s. 28(1) manners.
example : mannerOf { acquiredEntityIncorporatedInCanada := false } = none := by decide +kernel
-- A Canadian holding corporation that controls the operating company: (d)(i).
example : mannerOf { acquiredEntityCarriesOnBusiness := false } = some .dI := by decide +kernel
-- A corporation incorporated outside Canada that controls the operating
-- company: (d)(ii), even if the foreign-parent flag is not set.
example : mannerOf { acquiredEntityCarriesOnBusiness := false, acquiredEntityIncorporatedInCanada := false } = some .dII := by decide +kernel
-- The foreign-parent flag alone is enough for (d)(ii).
example : mannerOf { acquiresForeignParentCorporation := true } = some .dII := by decide +kernel
-- A partnership that carries on the business itself: (b)(i).
example : mannerOf { acquiredEntityIsCorporation := false } = some .b := by decide +kernel
-- The same, where control of a corporation is also acquired: not (b), and not
-- (d), because the partnership carries on the business itself.
example : mannerOf { acquiredEntityIsCorporation := false, acquiresAnyCorporation := true } = none := by decide +kernel
-- A partnership that controls a Canadian operating corporation: (d)(i).
example : mannerOf { acquiredEntityIsCorporation := false, acquiredEntityCarriesOnBusiness := false } = some .dI := by decide +kernel
-- A determination under s. 28(6.1) displaces s. 28(3), in the citation too.

/-! ## Canadian status (s. 26) -/

-- One Canadian with 60%: Canadian-controlled (s. 26(1)(a)).
example : canadianControlled { kind := .corporation, totalVotes := 100, holders := [⟨60, true, none⟩, ⟨40, false, none⟩] } = .met := by decide +kernel
-- A non-Canadian with 60%: not (s. 26(1)(b)).
example : canadianControlled { kind := .corporation, totalVotes := 100, holders := [⟨40, true, none⟩, ⟨60, false, none⟩] } = .notMet := by decide +kernel
-- Two Canadians in a voting group with 30% each: (a) by group.
example : canadianControlled { kind := .corporation, totalVotes := 100, holders := [⟨30, true, some 1⟩, ⟨30, true, some 1⟩, ⟨40, false, none⟩] } = .met := by decide +kernel
-- No majority holder, and Canadians own 30% in total: presumed not (s. 26(1)(d)) ...
def widelyHeld : EntityFacts := { kind := .corporation, totalVotes := 100, holders := [⟨10, true, none⟩, ⟨10, true, none⟩, ⟨10, true, none⟩, ⟨35, false, none⟩, ⟨35, false, none⟩] }
example : canadianControlled widelyHeld = .notMet := by decide +kernel
-- ... unless not controlled in fact and two-thirds of the board are Canadians.
example : canadianControlled { widelyHeld with notControlledInFact := .met, twoThirdsInClass := true } = .met := by decide +kernel
-- s. 26(6): 50/50 with a non-Canadian.
example : canadianControlled { kind := .corporation, totalVotes := 100, holders := [⟨50, true, none⟩, ⟨50, false, none⟩] } = .notMet := by decide +kernel
-- s. 26(2.31): ministerial determination (state-owned enterprise control).
example : canadianControlled { kind := .corporation, totalVotes := 100, holders := [⟨60, true, none⟩] }
    { s26_2_31 := true } = .notMet := by decide +kernel

/-! ## Enterprise value (Regulations ss. 3.3–3.5) -/

open CanadaMergers.ICA.Valuation

-- 100 million shares at $12.00, $300M non-operating liabilities, $100M cash:
-- $1.2B + $0.3B − $0.1B = $1.4B.
example : enterpriseValuePublic { classes := [.listed 100000000 1200], nonOperatingLiabilities := 300 * million, cash := 100 * million } = 1400 * million := by decide +kernel
-- Private company, 100% for $900M, $150M liabilities, $50M cash: $1.0B.
example : enterpriseValuePrivate { acquiringAll := true, investorConsideration := 900 * million, nonOperatingLiabilities := 150 * million, cash := 50 * million } = 1000 * million := by decide +kernel
-- 60% for $540M, the other 40% worth $360M: total acquisition value $900M.
example : totalAcquisitionValue { acquiringAll := false, investorConsideration := 540 * million, remainderFairMarketValue := 360 * million, nonOperatingLiabilities := 0, cash := 0 } = 900 * million := by decide +kernel
-- Asset deal: $500M + $50M assumed − $20M cash = $530M.
example : enterpriseValueAssets { consideration := 500 * million, assumedNonOperatingLiabilities := 50 * million, cashTransferred := 20 * million } = 530 * million := by decide +kernel
-- Trading period cutoff for a filing on March 15, 2026: February 1, 2026.
example : tradingPeriodCutoff ⟨2026, 3, 15⟩ = ⟨2026, 2, 1⟩ := by decide +kernel
example : tradingPeriodCutoff ⟨2026, 1, 15⟩ = ⟨2025, 12, 1⟩ := by decide +kernel

/-! ## Net benefit timeline (ss. 18–23) -/

open CanadaMergers.ICA.NetBenefit

-- Certified Monday March 2, 2026: 45 days to Thursday April 16.
example : (decisionDeadline { certified := ⟨2026, 3, 2⟩ }).2 = ⟨2026, 4, 16⟩ := by decide +kernel
-- s. 22 extension notice on April 16: 30 more days, to Saturday May 16.
example : (decisionDeadline { certified := ⟨2026, 3, 2⟩, s22Notice := some ⟨2026, 4, 16⟩ }).2 = ⟨2026, 5, 16⟩ := by decide +kernel
-- s. 21(2): national security notice on April 1, no order: 45 + 30 days after
-- the notice, to June 15.
example : (decisionDeadline { certified := ⟨2026, 3, 2⟩, ns := { notice := some ⟨2026, 4, 1⟩ } }).2 = ⟨2026, 6, 15⟩ := by decide +kernel
-- s. 21(4)/(7): order, then cleared on July 1: 30 days later, July 31.
example : (decisionDeadline { certified := ⟨2026, 3, 2⟩, ns := { notice := some ⟨2026, 4, 1⟩, order := some ⟨2026, 5, 10⟩, clearedNotice := some ⟨2026, 7, 1⟩ } }).2
    = ⟨2026, 7, 31⟩ := by decide +kernel
-- s. 21(9): deemed satisfied once the period passes with no notice.
example : decision { timeline := { certified := ⟨2026, 3, 2⟩ }, asOf := ⟨2026, 4, 17⟩ } = .deemedSatisfied := by decide +kernel
-- A s. 22 notice sent after the 45 days does not prevent that.
example : decision { timeline := { certified := ⟨2026, 3, 2⟩, s22Notice := some ⟨2026, 5, 1⟩ }, asOf := ⟨2026, 5, 15⟩ } = .deemedSatisfied := by decide +kernel
-- Certified June 8, 2026: the 45 days end on Thursday July 23. A satisfaction
-- notice counts if sent by then. One sent on July 24 comes after deemed approval.
def june8 : Timeline := { certified := ⟨2026, 6, 8⟩ }
example : decision { timeline := june8, asOf := ⟨2026, 8, 3⟩, satisfiedNotice := some ⟨2026, 7, 23⟩ } = .satisfied := by decide +kernel
example : decision { timeline := june8, asOf := ⟨2026, 8, 3⟩, satisfiedNotice := some ⟨2026, 7, 24⟩ } = .deemedSatisfied := by decide +kernel
-- Asked as at a day before the notice was sent, the review is still open.
example : decision { timeline := june8, asOf := ⟨2026, 7, 10⟩, satisfiedNotice := some ⟨2026, 7, 22⟩ } = .pending := by decide +kernel
example : decision { timeline := june8, asOf := ⟨2026, 7, 10⟩, s23Notice := some ⟨2026, 7, 22⟩, s23Result := some false } = .pending := by decide +kernel
-- Interpretation Act s. 26: certified September 10, 2026, day 45 is Sunday
-- October 25. The Minister can still send the notice on Monday October 26.
example : decision { timeline := { certified := ⟨2026, 9, 10⟩ }, asOf := ⟨2026, 10, 26⟩ } = .pending := by decide +kernel
example : decision { timeline := { certified := ⟨2026, 9, 10⟩ }, asOf := ⟨2026, 10, 26⟩, satisfiedNotice := some ⟨2026, 10, 26⟩ } = .satisfied := by decide +kernel
example : decision { timeline := { certified := ⟨2026, 9, 10⟩ }, asOf := ⟨2026, 10, 27⟩ } = .deemedSatisfied := by decide +kernel
-- The same for a national security notice or order: Monday October 26 is in time,
-- Tuesday is not.
example : decision { timeline := { certified := ⟨2026, 9, 10⟩, ns := { notice := some ⟨2026, 10, 26⟩ } }, asOf := ⟨2026, 10, 27⟩ } = .pending := by decide +kernel
example : (decisionDeadline { certified := ⟨2026, 9, 10⟩, ns := { notice := some ⟨2026, 10, 26⟩ } }).2 = ⟨2027, 1, 9⟩ := by decide +kernel
example : decision { timeline := { certified := ⟨2026, 9, 10⟩, ns := { order := some ⟨2026, 10, 26⟩ } }, asOf := ⟨2026, 10, 27⟩ } = .pending := by decide +kernel
example : decision { timeline := { certified := ⟨2026, 9, 10⟩, ns := { notice := some ⟨2026, 10, 27⟩ } }, asOf := ⟨2026, 10, 28⟩ } = .deemedSatisfied := by decide +kernel
-- and for a s. 22(1) notice, sent on the Monday: 30 days from then.
example : (decisionDeadline { certified := ⟨2026, 9, 10⟩, s22Notice := some ⟨2026, 10, 26⟩ }).2 = ⟨2026, 11, 25⟩ := by decide +kernel
-- After a s. 23(1) notice there is no deemed approval when the period ends.
example : decision { timeline := { certified := ⟨2026, 3, 2⟩ }, asOf := ⟨2026, 6, 1⟩, s23Notice := some ⟨2026, 4, 10⟩, satisfiedNotice := some ⟨2026, 5, 20⟩ } = .pending := by decide +kernel
-- Day 45 on a listed holiday: certified September 27, 2026, day 45 is Wednesday
-- November 11 (Remembrance Day).
example : decision { timeline := { certified := ⟨2026, 9, 27⟩, holidays := [⟨2026, 11, 11⟩] }, asOf := ⟨2026, 11, 12⟩ } = .pending := by decide +kernel
example : decision { timeline := { certified := ⟨2026, 9, 27⟩ }, asOf := ⟨2026, 11, 12⟩ } = .deemedSatisfied := by decide +kernel
example : decision { timeline := { certified := ⟨2026, 3, 2⟩ }, asOf := ⟨2026, 4, 16⟩ } = .pending := by decide +kernel
example : decision { timeline := { certified := ⟨2026, 3, 2⟩ }, asOf := ⟨2026, 6, 1⟩, s23Notice := some ⟨2026, 4, 10⟩, s23Result := some false } = .notSatisfied := by decide +kernel
example : deemedCompleteAfter ⟨2026, 3, 2⟩ = ⟨2026, 3, 17⟩ := by decide +kernel

/-! ## National security (Part IV.1 and SOR/2009-271) -/

open CanadaMergers.ICA.NationalSecurity

-- Notified investment certified March 2: s. 25.2(1) notice by April 16.
example : noticeDeadline (.notified ⟨2026, 3, 2⟩) = some ⟨2026, 4, 16⟩ := by decide +kernel
-- Notice sent April 10: s. 25.3(1) order by May 25.
example : orderDeadline (.notified ⟨2026, 3, 2⟩) (some ⟨2026, 4, 10⟩) = some ⟨2026, 5, 25⟩ := by decide +kernel
-- s. 25.1(c) minority investment implemented without filing on June 1, 2026:
-- the window runs five years, to June 1, 2031.
example : noticeDeadline (.partIV1Only none (some ⟨2026, 6, 1⟩)) = some ⟨2031, 6, 1⟩ := by decide +kernel
-- With the Schedule information certified July 2, 2026: 45 days, August 16.
example : noticeDeadline (.partIV1Only (some ⟨2026, 7, 2⟩) (some ⟨2026, 6, 1⟩)) = some ⟨2026, 8, 16⟩ := by decide +kernel
example : actionDeadline ⟨2026, 5, 25⟩ = ⟨2026, 7, 9⟩ := by decide +kernel
example : gicOrderDeadline ⟨2026, 7, 9⟩ = ⟨2026, 7, 29⟩ := by decide +kernel
example : mayImplement .noticeReceived = false := by decide +kernel
example : mayImplement .clearedAfterReview = true := by decide +kernel

/-! ## Points settled by the words of the Act -/

-- s. 14.11(2) sets one limit for s. 14(1)(c) and (d): no asset split needed.
def indirectTA (ev : CAD) : Case :=
  { investor := { tradeAgreement := true }, investment := .acquireControl .dII,
    values := { assetValue := 0, enterpriseValue := some ev } }
example : isOutcome (checkForYear (indirectTA (2179 * million)) 2026) .reviewable = true := by decide +kernel
example : isOutcome (checkForYear (indirectTA (2179 * million - 1)) 2026) .notifiable = true := by decide +kernel
-- s. 26(2.11): Canadian for Parts III and IV, not for Part IV.1.
def canadianExceptIV1 : Case :=
  { investor := { canadian := true, notCanadianS26_2_11 := true }, investment := .acquireControl .a }
example : isOutcome (checkForYear canadianExceptIV1 2026) .notApplicable = true := by decide +kernel
example : (checkForYear canadianExceptIV1 2026).partIV1Applies = true := by decide +kernel
example : (checkForYear { canadianExceptIV1 with s10_2 := true } 2026).partIV1Applies = false := by decide +kernel
-- s. 21(9): day 45 is April 16, 2026. A s. 23(1) notice that day counts; the next day is too late.
example : NetBenefit.decision { timeline := { certified := ⟨2026, 3, 2⟩ }, asOf := ⟨2026, 5, 1⟩, s23Notice := some ⟨2026, 4, 16⟩ } = .pending := by decide +kernel
example : NetBenefit.decision { timeline := { certified := ⟨2026, 3, 2⟩ }, asOf := ⟨2026, 5, 1⟩, s23Notice := some ⟨2026, 4, 17⟩ } = .deemedSatisfied := by decide +kernel
-- s. 25.3(3): barred once the notice of the order is received.
example : NationalSecurity.mayImplement .orderNoticeReceived = false := by decide

-- NSR s. 4: certified March 2, 2026, so a s. 25.2(1) notice is due by April 16. One
-- sent that day gives 45 more days for an order; one sent later changes nothing.
example : NationalSecurity.orderDeadline (.notified ⟨2026, 3, 2⟩) (some ⟨2026, 4, 16⟩) = some ⟨2026, 5, 31⟩ := by decide +kernel
example : NationalSecurity.orderDeadline (.notified ⟨2026, 3, 2⟩) (some ⟨2026, 8, 3⟩) = some ⟨2026, 4, 16⟩ := by decide +kernel

/-! ## Rules tested on their own -/

-- s. 3 "Canadian".
example : isCanadian .citizen = .met := by decide +kernel
example : isCanadian (.entity .met false) = .met := by decide +kernel
example : isCanadian (.entity .met true) = .notMet := by decide +kernel
example : isCanadian (.entity .undetermined false) = .undetermined := by decide +kernel
example : isCanadian .other = .notMet := by decide +kernel
-- s. 14.1(7)(b): a Canadian and a WTO investor own all the shares equally.
def halves : EntityFacts :=
  { kind := .corporation, totalVotes := 100,
    holders := [{ votes := 50, inClass := true }, { votes := 50, inClass := false }] }
example : investorControlled halves true = .met := by decide +kernel
example : investorControlled halves = .notMet := by decide +kernel
-- s. 28(2)(b): a majority, or one-third or more with control in fact.
example : controlsDirectly .corporation (Share.pct 51) .notMet = .met := by decide +kernel
example : controlsDirectly .corporation ⟨1, 3⟩ .met = .met := by decide +kernel
example : controlsDirectly .corporation (Share.pct 33) .met = .notMet := by decide +kernel
example : controlsDirectly .limitedPartnership (Share.pct 50) .met = .notMet := by decide +kernel
-- s. 28(1)(c): "all or substantially all" still open.
example : mannerUndetermined { assetDeal := true } = true := by decide +kernel
example : mannerUndetermined { assetDeal := true, allOrSubstantiallyAll := .notMet } = false := by decide +kernel
-- ss. 12, 15(b), 17(2)(b), 23(1).
example : NetBenefit.notificationDeadline ⟨2026, 6, 1⟩ = ⟨2026, 7, 1⟩ := by decide +kernel
example : NetBenefit.s15Deadline ⟨2026, 3, 2⟩ = ⟨2026, 4, 16⟩ := by decide +kernel
example : NetBenefit.postClosingApplicationDeadline ⟨2026, 6, 1⟩ = ⟨2026, 7, 1⟩ := by decide +kernel
example : NetBenefit.representationsDeadline ⟨2026, 6, 1⟩ = ⟨2026, 7, 1⟩ := by decide +kernel
example : NetBenefit.representationsDeadline ⟨2026, 6, 1⟩ (some ⟨2026, 8, 3⟩) = ⟨2026, 8, 3⟩ := by decide +kernel
-- NSR Regulations ss. 3, 5.1.
example : NationalSecurity.noOrderNoticeWindow (.notified ⟨2026, 3, 2⟩) none =
    some (⟨2026, 4, 16⟩, ⟨2026, 4, 21⟩) := by decide +kernel
example : NationalSecurity.extendedActionDeadline ⟨2026, 3, 2⟩ = ⟨2026, 4, 16⟩ := by decide +kernel
example : NationalSecurity.extendedActionDeadline ⟨2026, 3, 2⟩ (some ⟨2026, 5, 1⟩) = ⟨2026, 5, 1⟩ := by decide +kernel

end Tests.ICA
