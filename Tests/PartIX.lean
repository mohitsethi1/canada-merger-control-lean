import CanadaMergers.CompetitionAct.PartIX
import CanadaMergers.CompetitionAct.WaitingPeriod
import CanadaMergers.CompetitionAct.Affiliation
import CanadaMergers.CompetitionAct.NTR

/-! Worked examples for Competition Act Part IX. All use the 2026 amount
($93 million, s. 110) and the $400 million party-size threshold (s. 109). -/

namespace Tests.PartIX

open CanadaMergers
open CanadaMergers.CompetitionAct
open CanadaMergers.CompetitionAct.PartIX

def cfg2026 : Config := { transactionThreshold := 93 * million }

example : (Config.forYear 2026).map (·.transactionThreshold) = some (93 * million) := by decide +kernel
example : (Config.forYear 2023).isNone = true := by decide +kernel

def bigParties : PartySize := { assetsInCanada := 500 * million, revenues := 300 * million }
def smallParties : PartySize := { assetsInCanada := 350 * million, revenues := 300 * million }
def target120 : TargetSize := { assetsInCanada := 120 * million, revenuesFromAssets := 60 * million }
def target80 : TargetSize := { assetsInCanada := 80 * million, revenuesFromAssets := 85 * million }

/-- Private target, buying 40% (from 0%). 40% > 35%: notifiable. -/
def privateForty : Deal :=
  { parties := bigParties, tx := .shares target120 true false (Share.pct 0) (Share.pct 40) }
example : (check cfg2026 privateForty).notifiable = true := by decide +kernel

/-- Same, buying 30%: 30% is not more than 35%, so outside s. 110(3). -/
def privateThirty : Deal :=
  { parties := bigParties, tx := .shares target120 true false (Share.pct 0) (Share.pct 30) }
example : (check cfg2026 privateThirty).notifiable = false := by decide +kernel

/-- Public target, 25%: more than 20%, notifiable. -/
def publicTwentyFive : Deal :=
  { parties := bigParties, tx := .shares target120 true true (Share.pct 0) (Share.pct 25) }
example : (check cfg2026 publicTwentyFive).notifiable = true := by decide +kernel

/-- Target with $80M assets and $85M revenues: neither exceeds $93M. -/
def smallTarget : Deal :=
  { parties := bigParties, tx := .shares target80 true false (Share.pct 0) (Share.pct 100) }
example : (check cfg2026 smallTarget).notifiable = false := by decide +kernel
example : (check cfg2026 smallTarget).transactionSizeMet = false := by decide +kernel

/-- Parties with $350M assets and $300M revenues: under $400M (s. 109). -/
def smallPartiesDeal : Deal :=
  { parties := smallParties, tx := .shares target120 true false (Share.pct 0) (Share.pct 100) }
example : (check cfg2026 smallPartiesDeal).notifiable = false := by decide +kernel
example : (check cfg2026 smallPartiesDeal).partySizeMet = false := by decide +kernel

/-- Private target, already holding 40%: the limit becomes 50%
(s. 110(3)(b)(iii)). Going to 45% is not caught; going to 51% is. -/
def toFortyFive : Deal :=
  { parties := bigParties, tx := .shares target120 true false (Share.pct 40) (Share.pct 45) }
def toFiftyOne : Deal :=
  { parties := bigParties, tx := .shares target120 true false (Share.pct 40) (Share.pct 51) }
example : (check cfg2026 toFortyFive).notifiable = false := by decide +kernel
example : (check cfg2026 toFiftyOne).notifiable = true := by decide +kernel

/-- Asset purchase of an operating business with $120M assets in Canada. -/
def assetDeal : Deal := { parties := bigParties, tx := .assets target120 true }
example : (check cfg2026 assetDeal).notifiable = true := by decide +kernel

/-- Not an operating business: s. 110(2) does not apply. -/
def nonOperating : Deal := { parties := bigParties, tx := .assets target120 false }
example : (check cfg2026 nonOperating).notifiable = false := by decide +kernel

/-- Amalgamation: s. 110(4.1) needs at least two amalgamating entities (with
affiliates) each above $93M. -/
def amalgTwo : Deal :=
  { parties := bigParties, tx := .amalgamation target120 true
      [{ assetsInCanada := 450 * million, revenues := 0 }, { assetsInCanada := 100 * million, revenues := 0 }] }
def amalgOne : Deal :=
  { parties := bigParties, tx := .amalgamation target120 true
      [{ assetsInCanada := 450 * million, revenues := 0 }, { assetsInCanada := 50 * million, revenues := 40 * million }] }
example : (check cfg2026 amalgTwo).notifiable = true := by decide +kernel
example : (check cfg2026 amalgOne).notifiable = false := by decide +kernel

/-- s. 111(a): acquisition of real property or goods in the ordinary course
of business, if not all or substantially all of a business. -/
def ordinaryCourse : Deal := { assetDeal with exemptions := { ordinaryCourse := true } }
example : (check cfg2026 ordinaryCourse).notifiable = false := by decide +kernel

/-- s. 113(b): an advance ruling certificate was issued. -/
def withARC : Deal := { privateForty with exemptions := { arcIssued := true } }
example : (check cfg2026 withARC).notifiable = false := by decide +kernel

/-- s. 111 does not reach an amalgamation (s. 110(4) is not "subject to"
s. 111), so the ordinary-course flag does not exempt it. -/
def amalgOrdinary : Deal := { amalgTwo with exemptions := { ordinaryCourse := true } }
example : (check cfg2026 amalgOrdinary).notifiable = true := by decide +kernel

/-- Joint venture combination: s. 112 can exempt it where all its conditions
are met. -/
def jv : Deal := { parties := bigParties, tx := .combination target120 true }
def jvExempt : Deal :=
  { jv with exemptions := { jvAgreement := true, jvNoChangeOfControl := true, jvRestrictedAndTerminable := true } }
example : (check cfg2026 jv).notifiable = true := by decide +kernel
example : (check cfg2026 jvExempt).notifiable = false := by decide +kernel

/-- s. 123.1: administrative monetary penalty up to $10,000 a day. -/
example : maxAMP 30 = 300000 := by decide +kernel

/-- s. 119: a filing lapses one year after the notice is given and the
information supplied. -/
example : noticeStillEffective ⟨2026, 3, 1⟩ ⟨2027, 3, 1⟩ = true := by decide +kernel
example : noticeStillEffective ⟨2026, 3, 1⟩ ⟨2027, 3, 2⟩ = false := by decide +kernel

/-! ## Affiliation (s. 2(2)–(4), s. 108(2)) -/

-- 1 controls 2 and 3; 4 is the Crown and controls 5 and 6.
def group : Group :=
  [{ id := 1 }, { id := 2, controllers := [1] }, { id := 3, controllers := [1] },
   { id := 4, isCrown := true }, { id := 5, controllers := [4] }, { id := 6, controllers := [4] },
   { id := 7, controllers := [2] }]

example : affiliatedPartIX group 2 3 = true := by decide +kernel
example : affiliatedPartIX group 7 3 = true := by decide +kernel
example : isSubsidiaryOf group 7 1 = true := by decide +kernel
-- s. 2(3): a corporation is not a "subsidiary" of an individual who controls
-- it, but the two are affiliated (s. 2(2)(c)).
def founderGroup : Group := [{ id := 1, isIndividual := true }, { id := 2, controllers := [1] }]
example : isSubsidiaryOf founderGroup 2 1 = false := by decide +kernel
example : affiliated founderGroup 2 1 = true := by decide +kernel
-- s. 2(4)(c): 2 and 3 both control partnership 1 (profits, assets on dissolution).
-- s. 2(2)(b) then makes 2 and 3 affiliates, and 4, which 3 controls, as well.
def twoControllers : Group :=
  [{ id := 1, controllers := [2, 3] }, { id := 2 }, { id := 3 }, { id := 4, controllers := [3] }]
example : isSubsidiaryOf twoControllers 1 2 = true := by decide +kernel
example : isSubsidiaryOf twoControllers 1 3 = true := by decide +kernel
example : affiliated twoControllers 2 3 = true := by decide +kernel
example : affiliated twoControllers 2 4 = true := by decide +kernel
example : isSubsidiaryOf twoControllers 4 2 = false := by decide +kernel
-- s. 2(2)(c): an individual is affiliated only with what that individual controls.
def individualAndCo : Group :=
  [{ id := 1, controllers := [2, 3] }, { id := 2, isIndividual := true }, { id := 3 }]
example : affiliated individualAndCo 2 1 = true := by decide +kernel
example : affiliated individualAndCo 2 3 = false := by decide +kernel
-- s. 2(2)(a): two entities controlled by the same individual are affiliates.
example : affiliated [{ id := 1, isIndividual := true }, { id := 2, controllers := [1] },
  { id := 3, controllers := [1] }] 2 3 = true := by decide +kernel
-- s. 108(2): Crown control alone does not affiliate for Part IX ...
example : affiliatedPartIX group 5 6 = false := by decide +kernel
-- ... but it does for s. 113.
example : affiliatedS113 group 5 6 = true := by decide +kernel
example : affiliatedPartIX group 2 5 = false := by decide +kernel
-- s. 108(2) covers two entities both controlled by the Crown (5 and 6), not the
-- Crown and a corporation it controls (4 and 5).
example : affiliatedPartIX group 4 5 = true := by decide +kernel

-- s. 113(a): all the parties are affiliates of each other.
example : allAffiliatesOfEachOther group [5, 6] = true := by decide +kernel
example : allAffiliatesOfEachOther group [2, 5] = false := by decide +kernel
-- s. 2(4)(a): more than 50% of the votes, and enough to elect a majority.
example : corporationControlled (Share.pct 51) true = true := by decide
example : corporationControlled (Share.pct 50) true = false := by decide
example : corporationControlled (Share.pct 51) false = false := by decide
-- s. 2(4)(b)(ii): a corporation without share capital.
example : corporationControlledByCrown false true ⟨6, 10⟩ = true := by decide
example : corporationControlledByCrown false true ⟨5, 10⟩ = false := by decide
example : corporationControlledByCrown false false ⟨6, 10⟩ = false := by decide
-- s. 2(4)(c): more than 50% of the profits, or of the assets on dissolution.
example : nonCorporationControlled (Share.pct 50) (Share.pct 51) = true := by decide
example : nonCorporationControlled (Share.pct 50) (Share.pct 50) = false := by decide
-- NTR s. 15(1), (2).
example : NTR.securitizationExempt true true true = true := by decide
example : NTR.securitizationExempt true false false = true := by decide
example : NTR.securitizationExempt true false true = false := by decide
example : NTR.securitizationExempt false true false = false := by decide

/-! ## Waiting period (ss. 108(3)–(4), 114(2), 123) -/

open CanadaMergers.CompetitionAct.Waiting

def noHolidays : Calendar := {}
def canadaDay : Calendar := { holidays := [⟨2026, 7, 1⟩] }

-- Filed Monday June 1, 2026: the 30 days end Wednesday July 1.
example : (compute noHolidays { infoReceived := ⟨2026, 6, 1⟩ }).periodEnds = some ⟨2026, 7, 1⟩ := by decide +kernel
-- With Canada Day listed as a holiday, the period runs to July 2
-- (Interpretation Act s. 26: a period ending on a holiday).
example : (compute canadaDay { infoReceived := ⟨2026, 6, 1⟩ }).periodEndsAdjusted = some ⟨2026, 7, 2⟩ := by decide +kernel
example : (compute canadaDay { infoReceived := ⟨2026, 6, 1⟩ }).earliestCompletion = some ⟨2026, 7, 3⟩ := by decide +kernel

-- Submitted Friday June 5 after 5 p.m.: deemed received Monday June 8 (s. 108(4)).
example : deemedReceipt noHolidays ⟨2026, 6, 5⟩ true = ⟨2026, 6, 8⟩ := by decide +kernel
example : (compute noHolidays { infoReceived := deemedReceipt noHolidays ⟨2026, 6, 5⟩ true }).periodEnds
    = some ⟨2026, 7, 8⟩ := by decide +kernel

-- SIR sent in time; SIR information received Thursday September 10. Thirty
-- days later is Saturday October 10, a holiday under s. 108(3)(a). With no
-- other holidays listed the period runs to Monday October 12; but October 12,
-- 2026 is Thanksgiving, so list it (next test) to get the right answer.
def withSIR : Inputs :=
  { infoReceived := ⟨2026, 8, 3⟩, sirSent := some ⟨2026, 8, 28⟩, sirInfoReceived := some ⟨2026, 9, 10⟩ }
example : (compute noHolidays withSIR).sirTimely = true := by decide +kernel
example : (compute noHolidays withSIR).periodEnds = some ⟨2026, 10, 10⟩ := by decide +kernel
example : (compute noHolidays withSIR).periodEndsAdjusted = some ⟨2026, 10, 12⟩ := by decide +kernel
-- If Thanksgiving (October 12, 2026) is listed, it moves to October 13.
def thanksgiving : Calendar := { holidays := [⟨2026, 10, 12⟩] }
example : (compute thanksgiving withSIR).periodEndsAdjusted = some ⟨2026, 10, 13⟩ := by decide +kernel
-- SIR outstanding: no end date yet.
example : (compute noHolidays { withSIR with sirInfoReceived := none }).periodEnds = none := by decide +kernel
-- s. 108(3)(b): Christmas 2027 is a Saturday, so Monday 27 and Tuesday 28 are holidays.
example : isHoliday noHolidays ⟨2027, 12, 27⟩ = true := by decide +kernel
example : isHoliday noHolidays ⟨2027, 12, 28⟩ = true := by decide +kernel
example : isHoliday noHolidays ⟨2027, 12, 29⟩ = false := by decide +kernel

/-! ## NTR (SOR/87-348) -/

-- s. 2 "reference date": with no notification, 30 days before the transfer.
example : NTR.referenceDate none ⟨2026, 7, 31⟩ = ⟨2026, 7, 1⟩ := by decide +kernel
-- ss. 6–7: audited statements to a period end no more than 15 months before.
example : NTR.auditedStatementsUsable ⟨2025, 12, 31⟩ ⟨2026, 7, 1⟩ = true := by decide +kernel
example : NTR.auditedStatementsUsable ⟨2025, 3, 31⟩ ⟨2026, 7, 1⟩ = false := by decide +kernel
-- ss. 12(1)(b), 13(1)(b): within three months before July 1, 2026 is April 1 to
-- June 30.
example : NTR.booksDateUsable ⟨2026, 7, 1⟩ ⟨2026, 7, 1⟩ = false := by decide +kernel
example : NTR.booksDateUsable ⟨2026, 6, 30⟩ ⟨2026, 7, 1⟩ = true := by decide +kernel
example : NTR.booksDateUsable ⟨2026, 4, 1⟩ ⟨2026, 7, 1⟩ = true := by decide +kernel
example : NTR.booksDateUsable ⟨2026, 3, 31⟩ ⟨2026, 7, 1⟩ = false := by decide +kernel

end Tests.PartIX
