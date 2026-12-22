import CanadaMergers.CompetitionAct.Mergers

/-! Worked examples for Competition Act Part VIII (ss. 91–104). -/

namespace Tests.Mergers

open CanadaMergers
open CanadaMergers.CompetitionAct.Mergers

-- Shares are in hundredths of a percentage point: 40% = 4000.
def market : List Firm := [⟨1, 4000⟩, ⟨2, 3000⟩, ⟨3, 2000⟩, ⟨4, 1000⟩]

/-- Firms 3 and 4 (20% and 10%) merge. Before: 1600+900+400+100 = 3000.
After: 1600+900+900 = 3400. The index rises by 400, is above 1,800, and the
combined share is 30% (not more than 30%, but (b)(i) is met). -/
def p34 := presumption market [3, 4]
example : p34.preIndexX10000 = 3000 * 10000 := by decide
example : p34.postIndexX10000 = 3400 * 10000 := by decide
example : p34.partiesShareBp = 3000 := by decide
example : p34.triggered = true := by decide

/-- A merger of two small firms (5% and 3%) in an unconcentrated market:
the index rises by 30 only, so no presumption. -/
def flat : List Firm := [⟨1, 1500⟩, ⟨2, 1500⟩, ⟨3, 1500⟩, ⟨4, 1500⟩, ⟨5, 1500⟩, ⟨6, 1700⟩, ⟨7, 500⟩, ⟨8, 300⟩]
example : (presumption flat [7, 8]).triggered = false := by decide

/-- s. 92(3)(b)(ii) alone. Ten firms at 10%; two merge: index 1,000 to
1,200, combined share 20%: not triggered. Then 20% + 12% with seventeen firms
at 4%: index 816 to 1,296 (under 1,800), rise 480, combined share 32%:
triggered on share. -/
def tens : List Firm := (List.range 10).map (fun i => ⟨i, 1000⟩)
example : (presumption tens [0, 1]).triggered = false := by decide
def shareOnly : List Firm := [⟨100, 2000⟩, ⟨101, 1200⟩] ++ (List.range 17).map (fun i => ⟨i, 400⟩)
example : (presumption shareOnly [100, 101]).preIndexX10000 = 816 * 10000 := by decide
example : (presumption shareOnly [100, 101]).postIndexX10000 = 1296 * 10000 := by decide
example : (presumption shareOnly [100, 101]).triggered = true := by decide

/-- s. 92(2): presumption applies unless the contrary is proved. -/
example : slpc { significantIncrease := true } = .met := by decide
example : slpc { significantIncrease := true, contraryProved := .met } = .notMet := by decide
example : slpc { significantIncrease := false } = .undetermined := by decide
example : slpc { significantIncrease := false, assessment := .met } = .met := by decide

/-- s. 97: one year after substantial completion if notified or an ARC was
requested, otherwise three years. -/
example : limitationDeadline ⟨2026, 3, 31⟩ true = ⟨2027, 3, 31⟩ := by decide
example : limitationDeadline ⟨2026, 3, 31⟩ false = ⟨2029, 3, 31⟩ := by decide

/-- s. 103: completed within a year after the ARC, on the same information. -/
example : arcProtects ⟨2026, 1, 15⟩ ⟨2026, 9, 1⟩ false = true := by decide
example : arcProtects ⟨2026, 1, 15⟩ ⟨2027, 2, 1⟩ false = false := by decide
example : arcProtects ⟨2026, 1, 15⟩ ⟨2026, 9, 1⟩ true = false := by decide
-- Completed before the ARC was issued: not "within one year after" it.
example : arcProtects ⟨2026, 6, 1⟩ ⟨2026, 5, 1⟩ false = false := by decide +kernel

/-- s. 100: interim order durations. -/
example : interimInquiryOrderMaxEnd ⟨2026, 5, 1⟩ = ⟨2026, 5, 31⟩ := by decide
example : interimNotificationOrderMaxEnd ⟨2026, 5, 1⟩ true = ⟨2026, 5, 11⟩ := by decide
example : interimOrderExtensionMaxEnd ⟨2026, 5, 1⟩ = ⟨2026, 6, 30⟩ := by decide

/-- Putting it together: a merger that triggers the presumption, not
rebutted, applied for in time. -/
def facts : Section92Facts :=
  { merger := { acquiresControl := true },
    slpcInput := { significantIncrease := p34.triggered },
    substantialCompletion := some ⟨2026, 3, 31⟩,
    arcRequestedOrNotified := true,
    applicationDate := some ⟨2027, 1, 15⟩ }
example : orderAvailable facts = .met := by decide
-- Too late: application after the one-year limit.
example : orderAvailable { facts with applicationDate := some ⟨2027, 4, 1⟩ } = .notMet := by decide
-- s. 94(b): Minister of Finance certificate.
example : orderAvailable { facts with s94 := { financeMinisterCertified := true } } = .notMet := by decide
-- s. 95: while (a) and (e) are undecided, so is the answer; once both are met,
-- no order can be made.
def jointVenture : S95Facts :=
  { isUnincorporatedProjectOrRAndD := true, noChangeOfControl := true, writtenAgreement := true, restrictedAndTerminates := true }
example : orderAvailable { facts with s95 := jointVenture } = .undetermined := by decide +kernel
example : orderAvailable { facts with s95 := { jointVenture with wouldNotOtherwiseHappen := .met, lesseningOnlyAsRequired := .met } } = .notMet := by decide +kernel
-- s. 97: completed, but no application date given, so the limit cannot be
-- checked. A proposed merger has no s. 97 limit yet.
example : orderAvailable { facts with applicationDate := none } = .undetermined := by decide +kernel
example : orderAvailable { facts with substantialCompletion := none, applicationDate := none } = .met := by decide +kernel
-- s. 97(a): an ARC that was issued was requested, so the one-year limit applies
-- (to September 1, 2027) even if `arcRequestedOrNotified` is left out.
def arcFacts : Section92Facts :=
  { facts with arcRequestedOrNotified := false, arcIssuedOn := some ⟨2026, 1, 15⟩, arcNewInformation := true, substantialCompletion := some ⟨2026, 9, 1⟩ }
example : orderAvailable { arcFacts with applicationDate := some ⟨2028, 6, 1⟩ } = .notMet := by decide +kernel
example : orderAvailable { arcFacts with applicationDate := some ⟨2027, 6, 1⟩ } = .met := by decide +kernel
-- s. 103 does not bar the application if the merger was completed before the ARC.
example : orderAvailable { facts with substantialCompletion := some ⟨2026, 5, 1⟩, arcIssuedOn := some ⟨2026, 6, 1⟩ } = .met := by decide +kernel
-- s. 103: an ARC, the same information, and a merger not completed yet. Whether
-- the bar applies is still open.
def arcPending : Section92Facts :=
  { facts with substantialCompletion := none, applicationDate := none, arcIssuedOn := some ⟨2026, 1, 15⟩ }
example : orderAvailable arcPending = .undetermined := by decide +kernel
example : orderAvailable { arcPending with arcNewInformation := true } = .met := by decide +kernel
-- Still not completed more than one year after the ARC: s. 103 cannot apply.
example : orderAvailable { arcPending with applicationDate := some ⟨2027, 2, 1⟩ } = .met := by decide +kernel
-- Interpretation Act s. 26: completed February 28, 2026, so the year ends on Sunday
-- February 28, 2027. The application can be made on the Monday, not the Tuesday.
example : orderAvailable { facts with substantialCompletion := some ⟨2026, 2, 28⟩, applicationDate := some ⟨2027, 3, 1⟩ } = .met := by decide +kernel
example : orderAvailable { facts with substantialCompletion := some ⟨2026, 2, 28⟩, applicationDate := some ⟨2027, 3, 2⟩ } = .notMet := by decide +kernel
-- s. 103 keeps the plain one-year count: an ARC of February 28, 2026 and a merger
-- completed on Monday March 1, 2027 is outside it.
example : orderAvailable { facts with arcIssuedOn := some ⟨2026, 2, 28⟩, substantialCompletion := some ⟨2027, 3, 1⟩, applicationDate := some ⟨2027, 6, 1⟩ } = .met := by decide +kernel

-- The s. 93 factors are listed for reference (13 of them, including g.1–g.5).
example : s93Factors.length = 13 := by decide

-- ss. 100(3.1), 104(1.1): no completion while an interim application is pending.
example : mayComplete false true = false := by decide
example : mayComplete false false = true := by decide

end Tests.Mergers
