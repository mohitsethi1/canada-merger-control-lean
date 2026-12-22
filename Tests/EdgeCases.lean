import CanadaMergers.CompetitionAct.PartIX
import CanadaMergers.CompetitionAct.WaitingPeriod
import CanadaMergers.ICA.Review
import CanadaMergers.ICA.NetBenefit

/-! Boundary and edge-case tests: amounts exactly at a threshold, dates on a
weekend or in a leap year, and rules that are easy to misapply. All facts are
hypothetical. -/

namespace Tests.EdgeCases

open CanadaMergers
open CanadaMergers.CompetitionAct
open CanadaMergers.CompetitionAct.PartIX

def cfg : Config := { transactionThreshold := 93 * million }
def big : PartySize := { assetsInCanada := 500 * million, revenues := 300 * million }
def t120 : TargetSize := { assetsInCanada := 120 * million, revenuesFromAssets := 60 * million }

/-! ## Part IX amounts: "exceed" means strictly more -/

-- Parties at exactly $400M in both assets and revenues: not more than $400M.
example : partySizeMet cfg { assetsInCanada := 400 * million, revenues := 400 * million } = false := by decide +kernel
example : partySizeMet cfg { assetsInCanada := 400 * million + 1, revenues := 0 } = true := by decide +kernel
-- Target at exactly $93M: not more than $93M.
example : sizeExceeds cfg.transactionThreshold { assetsInCanada := 93 * million, revenuesFromAssets := 93 * million } = false := by decide +kernel
example : sizeExceeds cfg.transactionThreshold { assetsInCanada := 93 * million + 1, revenuesFromAssets := 0 } = true := by decide +kernel

-- Private target: 35% is not more than 35%; 36% is.
example : (check cfg { parties := big, tx := .shares t120 true false (Share.pct 0) (Share.pct 35) }).notifiable = false := by decide +kernel
example : (check cfg { parties := big, tx := .shares t120 true false (Share.pct 0) (Share.pct 36) }).notifiable = true := by decide +kernel
-- Public target: exactly 20% is not caught.
example : (check cfg { parties := big, tx := .shares t120 true true (Share.pct 0) (Share.pct 20) }).notifiable = false := by decide +kernel

-- Already above 50% and buying more, with no exemption flagged: the voting
-- test is met on the literal reading, with a warning. On ordinary facts
-- s. 113(a) exempts this, because the holder already controls the target.
def topUp : Deal := { parties := big, tx := .shares t120 true false (Share.pct 60) (Share.pct 70) }
example : (check cfg topUp).notifiable = true := by decide +kernel
example : (check cfg topUp).notes.any (fun n => n.cite == "s. 110(3)(b)(iii)") = true := by decide +kernel

/-! ## Which exemption reaches which transaction (s. 111) -/

-- s. 111(a) (real property or goods) does not exempt a share deal.
example : (check cfg { parties := big, tx := .shares t120 true false (Share.pct 0) (Share.pct 40), exemptions := { ordinaryCourse := true } }).notifiable = true := by decide +kernel
-- s. 111(a) does exempt an asset deal.
example : (check cfg { parties := big, tx := .assets t120 true, exemptions := { ordinaryCourse := true } }).notifiable = false := by decide +kernel
-- s. 111(b) (underwriting of shares) does not exempt an asset deal.
example : (check cfg { parties := big, tx := .assets t120 true, exemptions := { underwriting := true } }).notifiable = true := by decide +kernel
-- s. 111(c) (gift or succession) reaches any of them.
example : (check cfg { parties := big, tx := .assets t120 true, exemptions := { giftOrSuccession := true } }).notifiable = false := by decide +kernel

-- s. 111(f) (equity farm-in) can exempt an interest in a combination that is an
-- entity, such as a partnership (ss. 108(1), 110(6)), but not an asset deal.
def farmIn : Deal := { parties := big, tx := .combinationInterest t120 true (Share.pct 0) (Share.pct 40) (Share.pct 0) (Share.pct 40) }
example : (check cfg farmIn).notifiable = true := by decide +kernel
example : (check cfg { farmIn with exemptions := { resourceEquityFarmIn := true } }).notifiable = false := by decide +kernel
example : (check cfg { parties := big, tx := .assets t120 true, exemptions := { resourceEquityFarmIn := true } }).notifiable = true := by decide +kernel
-- NTR s. 15 (asset securitization) exempts an acquisition, not an amalgamation
-- or the forming of a combination.
example : (check cfg { parties := big, tx := .assets t120 true, exemptions := { assetSecuritization := true } }).notifiable = false := by decide +kernel
example : (check cfg { parties := big, tx := .combination t120 true, exemptions := { assetSecuritization := true } }).notifiable = true := by decide +kernel
example : (check cfg { parties := big, tx := .amalgamation t120 true [{ assetsInCanada := 94 * million, revenues := 0 }, { assetsInCanada := 450 * million, revenues := 0 }], exemptions := { assetSecuritization := true } }).notifiable = true := by decide +kernel
-- NTR s. 15 speaks of acquiring "assets", so it is not applied to voting shares,
-- to an interest in a combination, or to a mixed deal.
example : (check cfg { parties := big, tx := .shares t120 true false (Share.pct 0) (Share.pct 40), exemptions := { assetSecuritization := true } }).notifiable = true := by decide +kernel
example : (check cfg { farmIn with exemptions := { assetSecuritization := true } }).notifiable = true := by decide +kernel
example : (check cfg { parties := big, tx := .assetsAndShares t120 t120 true false (Share.pct 0) (Share.pct 40), exemptions := { assetSecuritization := true } }).notifiable = true := by decide +kernel
-- s. 113(a): a majority holder buying more is exempt, because all the parties
-- are already affiliates.
example : (check cfg { topUp with exemptions := { allPartiesAffiliates := true } }).notifiable = false := by decide +kernel

/-! ## s. 115(3)(b): "within twenty-one, and at least seven, days before" -/

-- Counted in clear days: 7 to 20.
def further (clearDays : Nat) : Deal :=
  { parties := big, tx := .shares t120 true false (Share.pct 40) (Share.pct 60), prior := { furtherAcquisitionNoticed := true, carriedOutAsDescribed := true, additionalNoticeDaysBefore := some clearDays, completedWithinOneYear := true } }
example : (check cfg (further 6)).notifiable = true := by decide +kernel
example : (check cfg (further 7)).notifiable = false := by decide +kernel
example : (check cfg (further 20)).notifiable = false := by decide +kernel
example : (check cfg (further 21)).notifiable = true := by decide +kernel

/-! ## s. 115 and mixed deals -/

-- A mixed asset and share deal whose asset leg alone exceeds $93M is still
-- notifiable even if the share limit was complied with in the last 3 years.
def mixed : Deal := { parties := big, tx := .assetsAndShares t120 { assetsInCanada := 10 * million, revenuesFromAssets := 0 } true false (Share.pct 0) (Share.pct 40), prior := { sameLimitWithinThreeYears := true } }
example : (check cfg mixed).notifiable = true := by decide +kernel
example : (check cfg mixed).s115Relief.isNone = true := by decide +kernel
-- The same relief does apply to a plain share deal.
example : (check cfg { parties := big, tx := .shares t120 true false (Share.pct 0) (Share.pct 40), prior := { sameLimitWithinThreeYears := true } }).notifiable = false := by decide +kernel
-- s. 115(2), (3): the relief is for an acquisition that passes the 50% limit, not
-- one that passes the 20% limit.
example : (check cfg { parties := big, tx := .shares t120 true true (Share.pct 10) (Share.pct 30), prior := { furtherAcquisitionNoticed := true, carriedOutAsDescribed := true, additionalNoticeDaysBefore := some 12, completedWithinOneYear := true } }).notifiable = true := by decide +kernel
example : (check cfg { parties := big, tx := .shares t120 true true (Share.pct 30) (Share.pct 55), prior := { furtherAcquisitionNoticed := true, carriedOutAsDescribed := true, additionalNoticeDaysBefore := some 12, completedWithinOneYear := true } }).notifiable = false := by decide +kernel

/-! ## Amalgamations (s. 110(4.1)): two groups must each exceed $93M -/

example : (check cfg { parties := big, tx := .amalgamation t120 true [{ assetsInCanada := 93 * million, revenues := 0 }, { assetsInCanada := 450 * million, revenues := 0 }] }).notifiable = false := by decide +kernel
example : (check cfg { parties := big, tx := .amalgamation t120 true [{ assetsInCanada := 94 * million, revenues := 0 }, { assetsInCanada := 450 * million, revenues := 0 }] }).notifiable = true := by decide +kernel

/-! ## Carry-forward of the s. 110 amount (s. 110(8)(b)(ii)) -/

-- 2027 has no confirmed amount, so 2026's $93M carries forward.
example : (Config.carriedForward 2027).map (·.transactionThreshold) = some (93 * million) := by decide +kernel
-- 2023: 2022 is not included either, so nothing is returned.
example : (Config.carriedForward 2023).isNone = true := by decide +kernel

/-! ## Dates -/

-- Leap years.
example : (⟨2028, 2, 28⟩ : Date).addDays 1 = ⟨2028, 2, 29⟩ := by decide +kernel
example : (⟨2027, 2, 28⟩ : Date).addDays 1 = ⟨2027, 3, 1⟩ := by decide +kernel
example : (⟨2100, 2, 28⟩ : Date).addDays 1 = ⟨2100, 3, 1⟩ := by decide +kernel
example : (⟨2028, 2, 29⟩ : Date).addYears 1 = ⟨2029, 2, 28⟩ := by decide +kernel

-- Hostile bid: Bureau notice to the target on Wednesday December 16, 2026.
-- Ten days later is Saturday December 26, so the target's deadline moves to
-- Monday December 28 (s. 108(3), Interpretation Act s. 26).
example : Waiting.hostileTargetDeadline ⟨2026, 12, 16⟩ = ⟨2026, 12, 26⟩ := by decide +kernel
example : Waiting.hostileTargetDeadlineAdjusted {} ⟨2026, 12, 16⟩ = ⟨2026, 12, 28⟩ := by decide +kernel

-- s. 119: notice given Friday November 27, 2026. One year later is Saturday
-- November 27, 2027, so a completion on Monday November 29 is still covered;
-- Tuesday November 30 is not.
example : noticeStillEffective ⟨2026, 11, 27⟩ ⟨2027, 11, 29⟩ = true := by decide +kernel
example : noticeStillEffective ⟨2026, 11, 27⟩ ⟨2027, 11, 30⟩ = false := by decide +kernel
-- Notice on June 1, 2026 and information on June 22, 2026: the year runs from
-- June 22, when both had been done.
example : noticeStillEffective (noticeAndInfoGiven := ⟨2026, 6, 22⟩) ⟨2027, 6, 15⟩ = true := by decide +kernel
-- A longer period that ends on Saturday January 15, 2028 also runs to the
-- Monday, but not to the Tuesday.
example : noticeStillEffective ⟨2026, 11, 27⟩ ⟨2028, 1, 17⟩ (some ⟨2028, 1, 15⟩) = true := by decide +kernel
example : noticeStillEffective ⟨2026, 11, 27⟩ ⟨2028, 1, 18⟩ (some ⟨2028, 1, 15⟩) = false := by decide +kernel
-- The Commissioner can lengthen the year, not shorten it.
example : noticeStillEffective ⟨2026, 4, 14⟩ ⟨2027, 2, 16⟩ (some ⟨2026, 9, 30⟩) = true := by decide +kernel

/-! ## Malformed shares fail every test -/

example : (⟨5, 0⟩ : Share).gtPct 20 = false := by decide +kernel
example : (⟨150, 100⟩ : Share).gtPct 50 = false := by decide +kernel
example : (⟨50, 100⟩ : Share).isHalf = true := by decide +kernel

end Tests.EdgeCases

namespace Tests.EdgeCasesICA

open CanadaMergers
open CanadaMergers.ICA

def y2026 : AnnualAmounts := { wto := 1452 * million, wtoSOE := 578 * million, tradeAgreement := 2179 * million }
def us : InvestorProfile := { wto := true, tradeAgreement := true }
def nonWTO : InvestorProfile := {}

/-! ## Amounts exactly at the limit are reviewable ("equal to or greater") -/

example : (check { investor := { wto := true }, investment := .acquireControl .a, values := { assetValue := 0, enterpriseValue := some (1452 * million) } } y2026).outcome == .reviewable := by decide +kernel
example : (check { investor := { wto := true, soe := true }, investment := .acquireControl .a, values := { assetValue := 578 * million } } y2026).outcome == .reviewable := by decide +kernel
example : (check { investor := nonWTO, investment := .acquireControl .a, values := { assetValue := 5 * million } } y2026).outcome == .reviewable := by decide +kernel
example : (check { investor := nonWTO, investment := .acquireControl .a, values := { assetValue := 5 * million - 1 } } y2026).outcome == .notifiable := by decide +kernel

/-! ## s. 10(2): the Crown exemption also takes the investment outside Part IV.1 -/

def crown : Case := { investor := us, investment := .acquireControl .a, values := { assetValue := 0, enterpriseValue := some (3000 * million) }, s10 := { f_crown := true } }
example : (check crown y2026).outcome == .exempt := by decide +kernel
example : (check crown y2026).partIV1Applies = false := by decide +kernel

/-! ## s. 26(3): a corporation deemed Canadian -/

def deemed : InvestorProfile := { deemedCanadianS26_3 := true }
example : (check { investor := deemed, investment := .acquireControl .a, values := { assetValue := 100 * million } } y2026).outcome == .notApplicable := by decide +kernel
-- Part IV.1 still applies (s. 26(3.1)).
example : (check { investor := deemed, investment := .acquireControl .a, values := { assetValue := 100 * million } } y2026).partIV1Applies = true := by decide +kernel
-- The deeming covers investments described in s. 14(1), not a new business.
example : (check { investor := deemed, investment := .establishNew } y2026).outcome == .notifiable := by decide +kernel

/-! ## Indirect acquisitions (s. 28(1)(d)(ii)) -/

-- Non-WTO investor, $60M of $600M in Canada: reviewable, may close first,
-- and the s. 16(1) "may not be implemented" note is not added.
def ind60 : Case := { investor := nonWTO, investment := .acquireControl .dII, values := { assetValue := 60 * million, canadianAssets := some (60 * million), allAssets := some (600 * million) } }
example : (check ind60 y2026).outcome == .reviewable := by decide +kernel
example : (check ind60 y2026).notes.any (fun n => n.cite == "s. 16(1)") = false := by decide +kernel

-- The $50M limit is tested on the Canadian assets ($40M), not on the
-- worldwide figure entered as the asset value ($600M).
def ind40 : Case := { investor := nonWTO, investment := .acquireControl .dII, values := { assetValue := 600 * million, canadianAssets := some (40 * million), allAssets := some (600 * million) } }
example : (check ind40 y2026).outcome == .notifiable := by decide +kernel

-- A WTO investor's indirect acquisition is not reviewable (s. 14.1(4)), even
-- without the s. 14(2) figures.
example : (check { investor := us, investment := .acquireControl .dII, values := { assetValue := 900 * million } } y2026).outcome == .notifiable := by decide +kernel

-- Exactly half the assets in Canada is not "more than 50%" (s. 14(2)), so the
-- indirect rule (paragraph (d)) applies.
example : s14Paragraph .dII { assetValue := 0, canadianAssets := some (300 * million), allAssets := some (600 * million) } = some "d" := by decide +kernel

/-! ## Net benefit: a national security notice sent too late does not extend -/

open CanadaMergers.ICA.NetBenefit

-- Certified March 2, 2026 (45 days to April 16). A s. 25.2(1) notice on
-- April 20 is after the 45-day period, so it does not extend it (s. 21(2)).
example : (decisionDeadline { certified := ⟨2026, 3, 2⟩, ns := { notice := some ⟨2026, 4, 20⟩ } }).2 = ⟨2026, 4, 16⟩ := by decide +kernel
-- Sent on April 16 itself, it is in time and moves the deadline later.
example : (decisionDeadline { certified := ⟨2026, 3, 2⟩, ns := { notice := some ⟨2026, 4, 16⟩ } }).2 ≠ ⟨2026, 4, 16⟩ := by decide +kernel
-- s. 22(1): a further period agreed after a s. 22 notice, to June 30.
def agreed : Timeline := { certified := ⟨2026, 3, 2⟩, s22Notice := some ⟨2026, 4, 10⟩, s22AgreedEnd := some ⟨2026, 6, 30⟩ }
example : (decisionDeadline agreed).2 = ⟨2026, 6, 30⟩ := by decide +kernel
-- s. 22(3): a national security order still extends it. Order on May 20, 45
-- days to July 4, then 30 more to August 3.
example : (decisionDeadline { agreed with ns := { notice := some ⟨2026, 4, 14⟩, order := some ⟨2026, 5, 20⟩ } }).2 = ⟨2026, 8, 3⟩ := by decide +kernel
-- s. 22(3) alone: a national security notice after the 30 days, but within the
-- agreed period, extends the deadline; one sent after the agreed period does
-- not. (Regulations s. 2(b) separately requires a s. 25.2(1) notice within 45
-- days after the certified date, here April 16. `decisionDeadline` does not
-- check that.)
example : (decisionDeadline { agreed with ns := { notice := some ⟨2026, 5, 20⟩ } }).2 = ⟨2026, 8, 3⟩ := by decide +kernel
example : (decisionDeadline { agreed with ns := { notice := some ⟨2026, 7, 1⟩ } }).2 = ⟨2026, 6, 30⟩ := by decide +kernel
-- A further period agreed under s. 21(2) counts only if s. 21(2) applies.
example : (decisionDeadline { certified := ⟨2026, 3, 2⟩, nsAgreedEnd := some ⟨2026, 8, 31⟩, ns := { notice := some ⟨2026, 4, 1⟩ } }).2 = ⟨2026, 8, 31⟩ := by decide +kernel
example : (decisionDeadline { certified := ⟨2026, 3, 2⟩, nsAgreedEnd := some ⟨2026, 8, 31⟩ }).2 = ⟨2026, 4, 16⟩ := by decide +kernel
-- s. 22(1): an extension notice sent after the 45 days (April 16) extends
-- nothing, even with an agreed further period.
example : (decisionDeadline { certified := ⟨2026, 3, 2⟩, s22Notice := some ⟨2026, 5, 1⟩ }).2 = ⟨2026, 4, 16⟩ := by decide +kernel
example : (decisionDeadline { certified := ⟨2026, 3, 2⟩, s22Notice := some ⟨2026, 5, 1⟩, s22AgreedEnd := some ⟨2026, 6, 30⟩ }).2 = ⟨2026, 4, 16⟩ := by decide +kernel
-- s. 21(6): with no s. 25.2(1) notice, an order extends the period only if it is
-- made before the 45 days end.
example : (decisionDeadline { certified := ⟨2026, 3, 2⟩, ns := { order := some ⟨2026, 4, 20⟩ } }).2 = ⟨2026, 4, 16⟩ := by decide +kernel
-- Order on April 10: 45 days to May 25, then 30 more to June 24.
example : (decisionDeadline { certified := ⟨2026, 3, 2⟩, ns := { order := some ⟨2026, 4, 10⟩ } }).2 = ⟨2026, 6, 24⟩ := by decide +kernel
-- s. 22(3): the same test against the 30 days after a s. 22 notice (May 10).
example : (decisionDeadline { certified := ⟨2026, 3, 2⟩, s22Notice := some ⟨2026, 4, 10⟩, ns := { order := some ⟨2026, 5, 20⟩ } }).2 = ⟨2026, 5, 10⟩ := by decide +kernel
-- s. 25.3(7): an extension notice sent after the 45 days that follow the order
-- (May 25), or an agreed period without a notice, extends nothing.
example : (decisionDeadline { certified := ⟨2026, 3, 2⟩, ns := { order := some ⟨2026, 4, 10⟩, extensionNotice := some ⟨2026, 7, 1⟩ } }).2 = ⟨2026, 6, 24⟩ := by decide +kernel
example : (decisionDeadline { certified := ⟨2026, 3, 2⟩, ns := { order := some ⟨2026, 4, 10⟩, extensionAgreedEnd := some ⟨2026, 9, 1⟩ } }).2 = ⟨2026, 6, 24⟩ := by decide +kernel
-- Sent in time on May 20: 45 days to July 4, then 30 more to August 3.
example : (decisionDeadline { certified := ⟨2026, 3, 2⟩, ns := { order := some ⟨2026, 4, 10⟩, extensionNotice := some ⟨2026, 5, 20⟩ } }).2 = ⟨2026, 8, 3⟩ := by decide +kernel
-- A period agreed under s. 22(1) that runs past the s. 21(2) date (here June 28)
-- is not cut short by the national security notice.
def agreedLong : Timeline := { agreed with s22AgreedEnd := some ⟨2026, 9, 30⟩, ns := { notice := some ⟨2026, 4, 14⟩ } }
example : (decisionDeadline agreedLong).2 = ⟨2026, 9, 30⟩ := by decide +kernel
example : decision { timeline := agreedLong, asOf := ⟨2026, 7, 1⟩ } = .pending := by decide +kernel

end Tests.EdgeCasesICA
