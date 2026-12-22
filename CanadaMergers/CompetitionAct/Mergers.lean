import CanadaMergers.Common.Basic
import CanadaMergers.Common.Date
import CanadaMergers.Common.Judgment

/-!
# Competition Act, Part VIII — mergers (ss. 91–104)

Source: Competition Act ss. 91–103 and 104, current to 2026-11-29
(source/competition-act-s2-and-part-VIII-mergers.md).

Rule-like parts, computed:
- the structural presumption in s. 92(2)–(4) (concentration index and share);
- the exceptions in s. 94 and s. 95 (from facts you supply);
- the limitation periods in s. 97;
- the one-year protection after an ARC, s. 103;
- the maximum durations of interim orders, s. 100(5)–(7).

Judgment, taken as input:
- whether there is a "merger" (s. 91: control over or significant interest in
  the whole or part of a business);
- whether the merger prevents or lessens, or is likely to prevent or lessen,
  competition substantially (s. 92(1)), with the s. 93 factors listed;
- s. 95(1)(a) and (e).

Note: s. 96 (the former efficiencies exception) is repealed (2023, c. 31,
s. 10). There is no efficiencies defence in the current text.
-/

namespace CanadaMergers.CompetitionAct.Mergers

open CanadaMergers

/-! ## s. 91 — what is a merger -/

/-- s. 91: "merger" means the acquisition or establishment, direct or
indirect, by one or more persons, whether by purchase or lease of shares or
assets, by amalgamation or by combination or otherwise, of control over or
significant interest in the whole or a part of a business of a competitor,
supplier, customer or other person.

Whether an interest is "significant" is a judgment, so it is an input. -/
structure MergerFacts where
  acquiresControl : Bool := false
  significantInterest : Finding := .undetermined
  deriving Repr

def isMerger (m : MergerFacts) : Finding :=
  if m.acquiresControl then .met else m.significantInterest

/-! ## s. 92(2)–(4) — the structural presumption -/

/-- A supplier (or customer) in a relevant market. `shareBp` is its market
share in hundredths of a percentage point (25% = 2500). -/
structure Firm where
  id : Nat
  shareBp : Nat
  deriving Repr

/-- s. 92(4): the concentration index is the sum of the squares of the
market shares of the suppliers or customers. With shares in percentage
points this gives the familiar 0–10,000 scale, which is the scale on which
the s. 92(3) values (100 and 1,800) make sense; the Act does not state the
unit. Computed here multiplied by 10,000 so that it stays exact. -/
def concentrationIndexX10000 (shares : List Nat) : Nat :=
  shares.foldl (fun acc s => acc + s * s) 0

def sumNat (xs : List Nat) : Nat := xs.foldl (· + ·) 0

/-- Post-merger shares on a static view: the parties' shares are added
together and other firms are unchanged. s. 92(3) asks what the index "is or
is likely to be" as a result of the merger; if you have a better forecast,
use `significantIncrease` directly. -/
def staticPostShares (market : List Firm) (parties : List Nat) : List Nat :=
  let combined := sumNat ((market.filter (fun f => parties.contains f.id)).map (·.shareBp))
  combined :: (market.filter (fun f => !parties.contains f.id)).map (·.shareBp)

/-- s. 92(3): (a) the concentration index increases by more than 100, and
(b) either (i) the index is more than 1,800 or (ii) the parties' market share
is more than 30%. Inputs are shares in hundredths of a percentage point.
These are the values in the Act. Regulations may prescribe different ones
(s. 92(5)), so check for any. -/
def significantIncrease (preShares postShares : List Nat) (partiesPostShareBp : Nat) : Bool :=
  let pre := concentrationIndexX10000 preShares
  let post := concentrationIndexX10000 postShares
  post > pre + 100 * 10000 &&
    (post > 1800 * 10000 || partiesPostShareBp > 3000)

structure PresumptionReport where
  /-- concentration index × 10,000 before and after -/
  preIndexX10000 : Nat
  postIndexX10000 : Nat
  partiesShareBp : Nat
  triggered : Bool
  deriving Repr

def presumption (market : List Firm) (parties : List Nat) : PresumptionReport :=
  let pre := market.map (·.shareBp)
  let post := staticPostShares market parties
  let combined := sumNat ((market.filter (fun f => parties.contains f.id)).map (·.shareBp))
  { preIndexX10000 := concentrationIndexX10000 pre,
    postIndexX10000 := concentrationIndexX10000 post,
    partiesShareBp := combined,
    triggered := significantIncrease pre post combined }

/-! ## s. 93 — factors -/

/-- s. 93: factors the Tribunal may have regard to in deciding whether a
merger prevents or lessens competition substantially. -/
def s93Factors : List Factor := [
  ⟨"s. 93(a)", "extent to which foreign products or foreign competitors provide or are likely to provide effective competition"⟩,
  ⟨"s. 93(b)", "whether the business, or a part of the business, of a party has failed or is likely to fail"⟩,
  ⟨"s. 93(c)", "extent to which acceptable substitutes are or are likely to be available"⟩,
  ⟨"s. 93(d)", "barriers to entry (tariff and non-tariff barriers to international trade, interprovincial barriers, regulatory control over entry) and any effect of the merger on them"⟩,
  ⟨"s. 93(e)", "extent to which effective competition remains or would remain"⟩,
  ⟨"s. 93(f)", "likelihood of removal of a vigorous and effective competitor"⟩,
  ⟨"s. 93(g)", "nature and extent of change and innovation in a relevant market"⟩,
  ⟨"s. 93(g.1)", "network effects within a market"⟩,
  ⟨"s. 93(g.2)", "whether the merger would contribute to the entrenchment of the market position of leading incumbents"⟩,
  ⟨"s. 93(g.3)", "effect on price or non-price competition, including quality, choice or consumer privacy"⟩,
  ⟨"s. 93(g.4)", "the change in concentration or market share brought about or likely"⟩,
  ⟨"s. 93(g.5)", "likelihood of express or tacit coordination between competitors"⟩,
  ⟨"s. 93(h)", "any other factor relevant to competition in an affected market"⟩
]

/-! ## s. 92(1)–(2) — substantial lessening or prevention -/

structure SLPCInput where
  /-- s. 92(2)–(3): found, on a balance of probabilities, in any relevant
  market (use `presumption` / `significantIncrease`) -/
  significantIncrease : Bool
  /-- s. 92(2): the parties prove the contrary on a balance of probabilities -/
  contraryProved : Finding := .undetermined
  /-- the assessment on the s. 93 factors where the presumption does not
  apply -/
  assessment : Finding := .undetermined
  notes : List FactorNote := []
  deriving Repr

/-- s. 92(2): where a significant increase is found, the Tribunal "shall also
find" a substantial lessening or prevention "unless the contrary is proved".
Otherwise the answer is the assessment on the facts. -/
def slpc (i : SLPCInput) : Finding :=
  if i.significantIncrease then
    match i.contraryProved with
    | .met => .notMet
    | _ => .met
  else i.assessment

/-! ## ss. 94, 95 — exceptions -/

structure S94Facts where
  /-- s. 94(a): substantially completed before the section came into force -/
  completedBeforeCommencement : Bool := false
  /-- s. 94(b): Bank Act / Cooperative Credit Associations Act / Insurance
  Companies Act / Trust and Loan Companies Act merger certified by the Minister
  of Finance as in the public interest -/
  financeMinisterCertified : Bool := false
  /-- s. 94(c): approved under Canada Transportation Act s. 53.2(7) and
  certified by the Minister of Transport -/
  transportApprovedAndCertified : Bool := false
  /-- s. 94(d): an arrangement authorized under Canada Transportation Act
  s. 53.73(8), authorization not revoked -/
  transportArrangementAuthorized : Bool := false
  deriving Repr

def s94Applies (f : S94Facts) : Bool :=
  f.completedBeforeCommencement || f.financeMinisterCertified ||
    f.transportApprovedAndCertified || f.transportArrangementAuthorized

/-- s. 95(1): combination formed otherwise than through a corporation to
undertake a specific project or a program of research and development. -/
structure S95Facts where
  isUnincorporatedProjectOrRAndD : Bool := false
  /-- s. 95(2): the section does not apply to an acquisition of assets of a
  combination -/
  isAcquisitionOfCombinationAssets : Bool := false
  /-- s. 95(1)(a): would not (or would not reasonably, given the risks) take
  place without the combination -/
  wouldNotOtherwiseHappen : Finding := .undetermined
  /-- s. 95(1)(b): no change in control over any party -/
  noChangeOfControl : Bool := false
  /-- s. 95(1)(c): all the persons who formed the combination are parties to a
  written agreement that imposes on one or more of them an obligation to
  contribute assets and governs a continuing relationship between them -/
  writtenAgreement : Bool := false
  /-- s. 95(1)(d): agreement restricts activities and terminates on completion
  of the project or program -/
  restrictedAndTerminates : Bool := false
  /-- s. 95(1)(e): no lessening beyond what is reasonably required -/
  lesseningOnlyAsRequired : Finding := .undetermined
  deriving Repr

def s95Applies (f : S95Facts) : Finding :=
  if !f.isUnincorporatedProjectOrRAndD || f.isAcquisitionOfCombinationAssets ||
     !f.noChangeOfControl || !f.writtenAgreement || !f.restrictedAndTerminates then .notMet
  else match f.wouldNotOtherwiseHappen, f.lesseningOnlyAsRequired with
    | .met, .met => .met
    | .notMet, _ => .notMet
    | _, .notMet => .notMet
    | _, _ => .undetermined

/-! ## s. 97 — limitation, s. 103 — ARC protection -/

/-- s. 97: no application under s. 92 (a) more than one year after substantial
completion, for a merger that was the subject of an ARC request or a s. 114
notification; (b) otherwise, more than three years after. Returns the last
day of that period as a plain calendar count. If that day is a Sunday or other
holiday, Interpretation Act s. 26 allows the application on the next day that is
not one; `orderAvailable` applies that. -/
def limitationDeadline (substantialCompletion : Date) (arcRequestedOrNotified : Bool) : Date :=
  substantialCompletion.addYears (if arcRequestedOrNotified then 1 else 3)

/-- s. 103: after an ARC, the Commissioner shall not apply under s. 92 solely
on the basis of the same or substantially the same information, if the
transaction is substantially completed within one year after the ARC. A
transaction completed before the ARC was issued is not covered. The dates carry
no time of day, so completion on the day of the ARC is taken to be after it. -/
def arcProtects (arcIssued substantialCompletion : Date) (newInformation : Bool) : Bool :=
  arcIssued.le substantialCompletion &&
    substantialCompletion.le (arcIssued.addYears 1) && !newInformation

/-! ## s. 100 — interim orders before an application -/

/-- s. 100(5): an order under s. 100(1)(a) (inquiry under way) "shall not
exceed thirty days". Returns the day 30 days after the day it takes effect.
If the day it takes effect counts as the first of the 30 days, the last day is
one day earlier. The Act does not say which, unlike s. 100(7) ("after"). -/
def interimInquiryOrderMaxEnd (takesEffect : Date) : Date := takesEffect.addDays 30

/-- s. 100(6): an order under s. 100(1)(b) (completion would contravene
s. 114) lasts at most 10 days (ex parte) or 30 days (otherwise) after s. 114
is complied with. -/
def interimNotificationOrderMaxEnd (s114CompliedOn : Date) (exParte : Bool) : Date :=
  s114CompliedOn.addDays (if exParte then 10 else 30)

/-- s. 100(7): extension to a day not more than 60 days after the order takes
effect. -/
def interimOrderExtensionMaxEnd (takesEffect : Date) : Date := takesEffect.addDays 60

/-! ## Completion bars pending interim applications -/

/-- s. 100(3.1) (application under s. 100(1) pending) and s. 104(1.1)
(application for an interim order under s. 104(1) in respect of a proposed
merger): the merger shall not be completed until the application has been
disposed of. -/
def mayComplete (s100ApplicationPending s104ApplicationPending : Bool) : Bool :=
  !s100ApplicationPending && !s104ApplicationPending

/-! ## Putting it together -/

structure Section92Facts where
  merger : MergerFacts
  slpcInput : SLPCInput
  s94 : S94Facts := {}
  s95 : S95Facts := {}
  /-- s. 98: against the same person the s. 92 application is against,
  proceedings have been commenced under s. 45 or 49, or an order has been made
  under s. 79 or 90.1, on the same or substantially the same facts. Proceedings
  or an order against someone else do not count. -/
  s98Bar : Bool := false
  /-- s. 97 / s. 103 timing -/
  substantialCompletion : Option Date := none
  /-- s. 97(a): an ARC was requested under s. 102 or the merger was notified
  under s. 114. An ARC date in `arcIssuedOn` counts as a request. -/
  arcRequestedOrNotified : Bool := false
  arcIssuedOn : Option Date := none
  /-- s. 103: true if the application would not rest solely on information that is
  the same, or substantially the same, as the information the ARC was based on.
  False assumes that it would, so the ARC can bar the application. -/
  arcNewInformation : Bool := false
  /-- s. 97: day of the s. 92 application. If the merger is completed and this is
  left out, the limitation period cannot be checked, so the answer is never
  `.met`. -/
  applicationDate : Option Date := none
  /-- Holidays under Interpretation Act s. 35(1) other than Sundays, for s. 26: an
  application due on a holiday may be made on the next day that is not one. -/
  holidays : List Date := []
  deriving Repr

/-- Whether the Tribunal may make an order under s. 92, given the inputs.
`.met` means an order is available; it remains a remedy in the Tribunal's
discretion ("the Tribunal may"). `.undetermined` means something it turns on
is still open: the merger or competition findings, s. 95(1)(a) or (e), the
application date for a completed merger (s. 97), or, for a merger with an ARC
that is not completed yet, whether it will be completed within one year after
the certificate (s. 103). -/
def orderAvailable (f : Section92Facts) : Finding :=
  -- A certificate that was issued was requested, so s. 97(a) applies.
  let oneYearLimit := f.arcRequestedOrNotified || f.arcIssuedOn.isSome
  let timeBarred := match f.substantialCompletion, f.applicationDate with
    | some c, some a => !(a.le ((limitationDeadline c oneYearLimit).lastDayS26 f.holidays))
    | _, _ => false
  -- Completed, but no application date given: s. 97 cannot be checked.
  let timeUnknown := f.substantialCompletion.isSome && f.applicationDate.isNone
  let arcBar := match f.arcIssuedOn, f.substantialCompletion with
    | some arc, some c => arcProtects arc c f.arcNewInformation
    | _, _ => false
  -- s. 103: a certificate, the same information, and a merger not completed yet.
  -- Completion within one year after the certificate would bar the application, so
  -- the point is open unless the application comes after that year.
  let arcOpen := match f.arcIssuedOn, f.substantialCompletion with
    | some arc, none => !f.arcNewInformation &&
        (match f.applicationDate with
          | some a => a.le (arc.addYears 1)
          | none => true)
    | _, _ => false
  let s95 := s95Applies f.s95
  if s94Applies f.s94 || f.s98Bar || timeBarred || arcBar then .notMet
  else if s95 == .met then .notMet
  else match isMerger f.merger, slpc f.slpcInput with
    | .met, .met => if s95 == .undetermined || timeUnknown || arcOpen then .undetermined else .met
    | .notMet, _ => .notMet
    | _, .notMet => .notMet
    | _, _ => .undetermined

end CanadaMergers.CompetitionAct.Mergers
