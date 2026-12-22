import CanadaMergers.Common.Basic
import CanadaMergers.Common.Date
import CanadaMergers.CompetitionAct.Thresholds
import CanadaMergers.CompetitionAct.NTR
import CanadaMergers.CompetitionAct.WaitingPeriod

/-!
# Competition Act, Part IX — is a proposed transaction notifiable?

Source: Competition Act, R.S.C. 1985, c. C-34, ss. 108–124, current to
2026-11-29, last amended 2026-03-26 (source/competition-act-part-IX.md).

`check` applies, in order:
1. the party-size test, s. 109;
2. the transaction-size test for the kind of transaction, s. 110(2)–(6),
   including the voting-share and combination-interest percentages and the
   amalgamation rule in s. 110(4.1);
3. the exemptions in ss. 111, 112 and 113 (and NTR s. 15 via s. 113(d)),
   each only where s. 110 makes the transaction "subject to" it;
4. the relief from a second notification in s. 115.

Figures go in already measured under the Notifiable Transactions
Regulations; see `CompetitionAct.NTR` for those rules.

Not modelled mechanically: s. 113.1 (anti-avoidance: if a transaction is
designed to avoid Part IX, ss. 114 to 123.1 apply to its substance). That is
a judgment about design and substance; if you think it applies, describe the
substance of the transaction as the input.
-/

namespace CanadaMergers.CompetitionAct.PartIX

open CanadaMergers

/-- Size figures for the parties together with their affiliates (s. 109(1);
NTR ss. 8–9), or for one amalgamating entity with its affiliates
(s. 110(4.1); NTR ss. 9.1–9.2). -/
structure PartySize where
  assetsInCanada : CAD
  /-- gross revenues from sales in, from or into Canada -/
  revenues : CAD
  deriving Repr

/-- Size figures for the thing whose size s. 110 measures: the assets
of an operating business that are to be acquired (s. 110(2)), the target
corporation and the entities it controls (s. 110(3)), the continuing entity (s. 110(4)), or the assets that are the
subject-matter of a combination (s. 110(5)–(6)). NTR ss. 10–11.

Assets of the corporation or continuing entity exclude equity interests in
the entities it controls (s. 110(3)(a)(i), 110(4)(a)). -/
structure TargetSize where
  assetsInCanada : CAD
  /-- gross revenues from sales in, from or into Canada generated from all the
  assets concerned, whether or not those assets are in Canada
  (s. 110(2)–(6)). NTR s. 11 is narrower: it speaks of sales "in or from
  Canada generated from the assets in Canada". The code does not choose between
  them. The s. 110 figure is never the smaller of the two, so it is the cautious
  one to enter. Note which base you used. -/
  revenuesFromAssets : CAD
  deriving Repr

/-- The kinds of proposed transaction to which Part IX applies (s. 110(1)). -/
inductive Transaction where
  /-- s. 110(2): acquisition of assets of an operating business -/
  | assets (business : TargetSize) (operatingBusiness : Bool)
  /-- s. 110(3): acquisition of voting shares of a corporation that carries on
  an operating business or controls an entity that does. `before` and `after`
  are the votes carried by the voting shares held by the acquirer(s) together
  with their affiliates, as a share of the votes attached to all outstanding
  voting shares. For `before`, that is a reading: s. 110(3)(b)(iii) mentions only
  "the person or persons" acquiring (CHOICES.md, item 3). -/
  | shares (corp : TargetSize) (operatingBusiness : Bool) (publiclyTraded : Bool)
      (before after : Share)
  /-- s. 110(3.1): one transaction completed through both an acquisition of
  assets under s. 110(2) and of shares under s. 110(3); the asset and revenue
  figures are aggregated. -/
  | assetsAndShares (assetPart sharePart : TargetSize) (operatingBusiness : Bool)
      (publiclyTraded : Bool) (before after : Share)
  /-- s. 110(4), (4.1): amalgamation of two or more entities. `amalgamating`
  lists each amalgamating entity together with its affiliates.
  `operatingBusiness` is true if at least one of the amalgamating entities
  carries on an operating business or controls an entity that does. -/
  | amalgamation (continuing : TargetSize) (operatingBusiness : Bool)
      (amalgamating : List PartySize)
  /-- s. 110(5): two or more persons combining to carry on business otherwise
  than through a corporation, where one or more of them, or of their
  affiliates, contributes assets forming all or part of an operating business
  that those persons or affiliates carry on. -/
  | combination (subject : TargetSize) (operatingBusinessContributed : Bool)
  /-- s. 110(6): acquisition of an interest in a combination that carries on
  an operating business otherwise than through a corporation. Shares are of
  profits and of assets on dissolution, held with affiliates. -/
  | combinationInterest (subject : TargetSize) (operatingBusiness : Bool)
      (profitsBefore profitsAfter assetsBefore assetsAfter : Share)
  deriving Repr

/-- Facts bearing on the exemptions. Each flag is a finding you make on the
facts; the text of the provision is in the comment. -/
structure Exemptions where
  /-- s. 111(a): acquisition of real property or goods in the ordinary course
  of business, where the acquirer(s) would not, as a result, hold all or
  substantially all of the assets of a business or of an operating segment of
  a business. -/
  ordinaryCourse : Bool := false
  /-- s. 111(b): acquisition of voting shares or of an interest in a
  combination solely for the purpose of underwriting (within s. 5(2)). -/
  underwriting : Bool := false
  /-- s. 111(c): acquisition resulting from a gift, intestate succession or
  testamentary disposition. -/
  giftOrSuccession : Bool := false
  /-- s. 111(d): acquisition of collateral or receivables, or resulting from a
  foreclosure or default or forming part of a debt work-out, by a creditor in
  or pursuant to a credit transaction entered into in good faith in the
  ordinary course of business. -/
  creditorAcquisition : Bool := false
  /-- s. 111(e): acquisition of a Canadian resource property (ITA s. 66(15))
  under a written agreement providing for transfer only if the acquirer incurs
  exploration or development expenses. -/
  resourcePropertyFarmIn : Bool := false
  /-- s. 111(f): acquisition of equity interests in an entity under a written
  agreement providing for their creation only if the acquirer incurs
  exploration or development expenses on a Canadian resource property the
  entity has the right to explore or develop, where the entity has no
  significant assets other than that property. -/
  resourceEquityFarmIn : Bool := false
  /-- s. 112(a): all persons forming the combination are parties to a written
  agreement (or one intended to be put in writing) imposing an obligation to
  contribute assets and governing a continuing relationship. -/
  jvAgreement : Bool := false
  /-- s. 112(b): no change in control over any party would result. -/
  jvNoChangeOfControl : Bool := false
  /-- s. 112(c): the agreement restricts the range of activities and contains
  provisions allowing for its orderly termination. -/
  jvRestrictedAndTerminable : Bool := false
  /-- s. 113(a): all the parties are affiliates of each other (see
  `CompetitionAct.allAffiliatesOfEachOther`). For an acquisition of shares or of
  an interest in a combination, the parties are the acquirer(s) and the
  corporation or combination, not the seller (s. 109(2)). -/
  allPartiesAffiliates : Bool := false
  /-- s. 113(a.1): the Minister of Finance has certified under s. 94(b) that the
  transaction is or would be in the public interest. -/
  financeMinisterCertificate : Bool := false
  /-- s. 113(b): the Commissioner has issued an advance ruling certificate
  under s. 102. -/
  arcIssued : Bool := false
  /-- s. 113(c): the Commissioner (or an authorized person) waived the
  notification obligation, during the year preceding completion, because
  substantially similar information was supplied with an ARC request. -/
  waiverWithinPriorYear : Bool := false
  /-- s. 113(d) with NTR s. 15: exempt asset securitization (see
  `NTR.securitizationExempt`). It covers acquisitions of assets, so it is applied
  to asset deals only; see `exemptionsFound`. -/
  assetSecuritization : Bool := false
  deriving Repr

/-- Facts for s. 115 (no second notification for a later share or
combination-interest acquisition). -/
structure PriorCompliance where
  /-- s. 115(1): s. 114 was complied with, in relation to the same limit in
  s. 110(3) or (6), and this acquisition would take the acquirer over that limit
  within the three years immediately following. Measure to the acquisition, not
  to signing. -/
  sameLimitWithinThreeYears : Bool := false
  /-- s. 115(2): at the time of an earlier compliance triggered by the 20% or
  35% limit, notice of this further acquisition (taking the acquirer over 50%)
  was given with a detailed written description of its steps. The relief is given
  only if the 50% limit applies to the deal entered and would be exceeded. -/
  furtherAcquisitionNoticed : Bool := false
  /-- s. 115(3)(a): carried out in accordance with that description. -/
  carriedOutAsDescribed : Bool := false
  /-- s. 115(3)(b): clear days between the day the additional written notice was
  given and the day of the further acquisition, leaving out both days; it must
  be 7 to 20. The notice must be given "within twenty-one, and at least seven,
  days before". "At least" seven means seven clear days (Interpretation Act
  s. 27(1)). "Within" twenty-one leaves out only the acquisition day
  (s. 27(5)), so the earliest day is 21 days before, which is 20 clear days.
  s. 108(3) applies both rules. -/
  additionalNoticeDaysBefore : Option Nat := none
  /-- s. 115(4): the further acquisition is completed within one year after
  the s. 115(2) notice. -/
  completedWithinOneYear : Bool := false
  deriving Repr

structure Deal where
  /-- the parties to the transaction with their affiliates (s. 109). For a
  share acquisition the parties are the acquirer(s) and the corporation whose
  shares are acquired; for a combination interest, the acquirer(s) and the
  combination (s. 109(2)). -/
  parties : PartySize
  tx : Transaction
  exemptions : Exemptions := {}
  prior : PriorCompliance := {}
  deriving Repr

structure Config where
  partyThreshold : CAD := partySizeThreshold
  /-- the amount under s. 110(7) or (8) for the year -/
  transactionThreshold : CAD
  deriving Repr

/-- The configuration for a year whose s. 110 amount is confirmed (see
`transactionSizeThreshold`). -/
def Config.forYear (year : Nat) : Option Config :=
  (transactionSizeThreshold year).map (fun t => { transactionThreshold := t })

/-- s. 110(8)(b)(ii): until the Minister publishes an amount for a year, the
previous year's amount applies. This returns the previous year's confirmed
amount for a year that has none confirmed here. It is right only if no
amount has been prescribed or published for that year yet, so check the
Canada Gazette and the Bureau's site first. -/
def Config.carriedForward (year : Nat) : Option Config :=
  match transactionSizeThreshold year with
  | some t => some { transactionThreshold := t }
  | none => (transactionSizeThreshold (year - 1)).map (fun t => { transactionThreshold := t })

/-! ## The tests -/

/-- s. 109(1): the parties with their affiliates have assets in Canada, or
gross revenues from sales in, from or into Canada, exceeding $400M. -/
def partySizeMet (cfg : Config) (p : PartySize) : Bool :=
  p.assetsInCanada > cfg.partyThreshold || p.revenues > cfg.partyThreshold

/-- The "would exceed" test shared by s. 110(2)–(6). -/
def sizeExceeds (threshold : CAD) (t : TargetSize) : Bool :=
  t.assetsInCanada > threshold || t.revenuesFromAssets > threshold

/-- s. 110(3)(b): the voting percentage that must be exceeded: (i) 20% if any
voting shares are publicly traded; (ii) 35% if none are; (iii) 50% if the
acquirer(s) already own more than the percentage in (i) or (ii). -/
def votingLimit (publiclyTraded : Bool) (before : Share) : Nat :=
  let base := if publiclyTraded then 20 else 35
  if before.gtPct base then 50 else base

/-- s. 110(3)(b): after the acquisition the acquirer(s) with affiliates would
own voting shares carrying more than the applicable percentage of the votes. -/
def votingTestMet (publiclyTraded : Bool) (before after : Share) : Bool :=
  after.gtPct (votingLimit publiclyTraded before)

/-- s. 110(6)(b): more than 35% of profits or of assets on dissolution, or,
if already so entitled, more than 50%. -/
def combinationInterestTestMet (profitsBefore profitsAfter assetsBefore assetsAfter : Share) : Bool :=
  let already := profitsBefore.gtPct 35 || assetsBefore.gtPct 35
  if already then profitsAfter.gtPct 50 || assetsAfter.gtPct 50
  else profitsAfter.gtPct 35 || assetsAfter.gtPct 35

/-- s. 110(4.1): at least two amalgamating entities, each with its affiliates,
exceed the s. 110(7)/(8) amount in assets in Canada or in gross revenues. -/
def amalgamationPartiesMet (threshold : CAD) (groups : List PartySize) : Bool :=
  (groups.filter (fun g => g.assetsInCanada > threshold || g.revenues > threshold)).length ≥ 2

/-- s. 110(2)–(6): whether the transaction falls within the section. -/
def transactionSizeMet (cfg : Config) : Transaction → Bool
  | .assets b op => op && sizeExceeds cfg.transactionThreshold b
  | .shares c op pub before after =>
      op && sizeExceeds cfg.transactionThreshold c && votingTestMet pub before after
  | .assetsAndShares a s op pub before after =>
      -- s. 110(2) on the assets alone, or the aggregated figures (s. 110(3.1))
      -- where the share part is an acquisition referred to in s. 110(3)
      -- (i.e. its voting test is met). Reading 110(3.1) as requiring the
      -- 110(3)(b) test for the share part is one reading (CHOICES.md, item 1).
      op && (sizeExceeds cfg.transactionThreshold a ||
        (votingTestMet pub before after &&
          sizeExceeds cfg.transactionThreshold
            ⟨a.assetsInCanada + s.assetsInCanada, a.revenuesFromAssets + s.revenuesFromAssets⟩))
  | .amalgamation cont op groups =>
      op && sizeExceeds cfg.transactionThreshold cont &&
        amalgamationPartiesMet cfg.transactionThreshold groups
  | .combination subj op => op && sizeExceeds cfg.transactionThreshold subj
  | .combinationInterest subj op pb pa ab aa =>
      op && sizeExceeds cfg.transactionThreshold subj && combinationInterestTestMet pb pa ab aa

/-! ## Exemptions -/

/-- s. 110(2), (3), (6) are "subject to" s. 111; (4) and (5) are not. -/
def s111Applies : Transaction → Bool
  | .assets .. => true
  | .shares .. => true
  | .assetsAndShares .. => true
  | .combinationInterest .. => true
  | _ => false

/-- s. 110(5), (6) are "subject to" s. 112. -/
def s112Applies : Transaction → Bool
  | .combination .. => true
  | .combinationInterest .. => true
  | _ => false

/-- Which kinds of transaction each s. 111 paragraph can describe, from its
own words: (a) "real property or goods" and (e) "a Canadian resource
property" are asset acquisitions; (b) "voting shares or ... an interest in a
combination"; (c) "voting shares, an interest in a combination or assets";
(d) collateral, receivables, foreclosure, default or work-out (any of them);
(f) "equity interests in an entity", which under s. 108(1) means shares of a
corporation or, for any other entity, interests in its profits or in its assets
on dissolution (here, voting shares, or an interest in a combination that is an
entity). For a mixed deal under s. 110(3.1) only (c) and (d) are applied automatically, because the
others can describe only one leg of it; see `warnings`. -/
def isAssetDeal : Transaction → Bool
  | .assets .. => true
  | _ => false
def isShareDeal : Transaction → Bool
  | .shares .. => true
  | _ => false
def isInterestDeal : Transaction → Bool
  | .combinationInterest .. => true
  | _ => false

def exemptionsFound (d : Deal) : List Note :=
  let e := d.exemptions
  let s111 := s111Applies d.tx
  let s112 := s112Applies d.tx
  let a := isAssetDeal d.tx
  let sh := isShareDeal d.tx
  let ci := isInterestDeal d.tx
  let items : List (Bool × Note) := [
    (s111 && a && e.ordinaryCourse, ⟨"s. 111(a)", "ordinary-course acquisition of real property or goods"⟩),
    (s111 && (sh || ci) && e.underwriting, ⟨"s. 111(b)", "acquisition solely for underwriting"⟩),
    (s111 && e.giftOrSuccession, ⟨"s. 111(c)", "gift, intestate succession or testamentary disposition"⟩),
    (s111 && e.creditorAcquisition, ⟨"s. 111(d)", "creditor acquisition in a good-faith ordinary-course credit transaction"⟩),
    (s111 && a && e.resourcePropertyFarmIn, ⟨"s. 111(e)", "farm-in of a Canadian resource property"⟩),
    (s111 && (sh || ci) && e.resourceEquityFarmIn, ⟨"s. 111(f)", "equity farm-in for a Canadian resource property"⟩),
    (s112 && e.jvAgreement && e.jvNoChangeOfControl && e.jvRestrictedAndTerminable,
      ⟨"s. 112", "combination that is a joint venture meeting paras. (a) to (c)"⟩),
    (e.allPartiesAffiliates, ⟨"s. 113(a)", "all parties are affiliates of each other"⟩),
    (e.financeMinisterCertificate, ⟨"s. 113(a.1)", "Minister of Finance public-interest certificate under s. 94(b)"⟩),
    (e.arcIssued, ⟨"s. 113(b)", "advance ruling certificate issued under s. 102"⟩),
    (e.waiverWithinPriorYear, ⟨"s. 113(c)", "notification waived within the preceding year after an ARC request"⟩),
    -- NTR s. 15 exempts "an acquisition of financial assets" (1) and "an
    -- acquisition of assets other than financial assets" (2). It does not cover an
    -- amalgamation or the forming of a combination. NTR s. 2 leaves "a voting share
    -- of a corporation or an interest in a combination" out of "financial asset",
    -- and the Act treats those two apart from "assets" (ss. 110(2), (3), (6),
    -- 111(c), 114(1)(a)). So the flag is applied to asset deals only. For a mixed
    -- deal, see `warnings`.
    (a && e.assetSecuritization, ⟨"s. 113(d); NTR s. 15", "asset securitization transaction"⟩)
  ]
  (items.filter (fun p => p.1)).map (fun p => p.2)

/-- s. 115: whether a share or combination-interest acquisition needs no
fresh notice. -/
def priorComplianceRelief (d : Deal) : Option Note :=
  -- s. 115(1) covers "a proposed acquisition of voting shares or of an
  -- interest in a combination". A mixed deal under s. 110(3.1) also acquires
  -- assets, so it is not given the relief automatically; see `warnings`.
  let isInterestAcq := match d.tx with
    | .shares .. => true
    | .combinationInterest .. => true
    | _ => false
  -- s. 115(2), (3): only a further acquisition "that would result in a fifty per
  -- cent limit ... being exceeded".
  let over50 := match d.tx with
    | .shares _ _ pub before after => votingLimit pub before == 50 && after.gtPct 50
    | .combinationInterest _ _ pb pa ab aa =>
        (pb.gtPct 35 || ab.gtPct 35) && (pa.gtPct 50 || aa.gtPct 50)
    | _ => false
  let p := d.prior
  if !isInterestAcq then none
  else if p.sameLimitWithinThreeYears then
    some ⟨"s. 115(1)", "same s. 110(3)/(6) limit already complied with within the previous three years"⟩
  else
    let noticeOk := match p.additionalNoticeDaysBefore with
      | some n => 7 ≤ n && n ≤ 20
      | none => false
    if over50 && p.furtherAcquisitionNoticed && p.carriedOutAsDescribed && noticeOk && p.completedWithinOneYear then
      some ⟨"s. 115(2)–(4)", "further acquisition over 50% noticed at the earlier filing, carried out as described, additional notice within 21, and at least 7, days before, completed within one year"⟩
    else none

/-! ## The result -/

structure Result where
  partySizeMet : Bool
  transactionSizeMet : Bool
  exemptions : List Note
  s115Relief : Option Note
  /-- notice under s. 114(1) is required before completion -/
  notifiable : Bool
  notes : List Note
  deriving Repr

def warnings (d : Deal) : List Note :=
  let above50 : Note := ⟨"s. 110(3)(b)(iii)", "acquirer and its affiliates already hold more than 50% of the votes. Check s. 113(a) first: a holder of more than 50% of the votes normally controls the corporation already (s. 2(4)(a)), and the parties to a share acquisition are the acquirer(s) and the corporation (s. 109(2)(a)), so all the parties are usually affiliates of each other and the acquisition is exempt. If so, set `allPartiesAffiliates`. On a mixed deal, check the parties to the asset part too. If s. 113(a) does not apply, this model treats the voting test as met, because s. 110(3)(b) read literally asks only whether the acquirer would own more than 50% after the acquisition. Whether notice is required also depends on the size tests, any exemption and s. 115. But s. 110(3)(b) says \"as a result of the proposed acquisition\" and s. 115 speaks of a limit being \"exceeded\", which suggests a limit already passed is not caught again. The words do not settle the point."⟩
  let affiliates : Note := ⟨"s. 110(3)(b)(iii)", "the 50% limit applies if \"the person or persons\" already own more than 20% or 35%. This model counts affiliates' existing shares in that test (the before figure is held with affiliates). If an affiliate, not the acquirer, holds the existing shares, consider whether the 20% or 35% limit applies instead."⟩
  let w1 : List Note := match d.tx with
    | .shares _ _ pub before _ =>
        (if before.gtPct 50 then [above50] else []) ++
        (if votingLimit pub before == 50 && !before.gtPct 50 then [affiliates] else [])
    | .assetsAndShares _ _ _ pub before _ =>
        (if before.gtPct 50 then [above50] else []) ++
        (if votingLimit pub before == 50 && !before.gtPct 50 then [affiliates] else [])
    | _ => []
  let e := d.exemptions
  let flagged := e.ordinaryCourse || e.underwriting || e.resourcePropertyFarmIn || e.resourceEquityFarmIn || e.assetSecuritization
  let w3 : List Note := match d.tx with
    | .assetsAndShares .. =>
        (if flagged then [⟨"s. 111; NTR s. 15", "s. 111(a), (b), (e) or (f), or asset securitization (NTR s. 15), was flagged on a mixed asset and share deal. Each of those can describe only one leg, so it was not applied. Check whether the other leg is notifiable on its own."⟩] else []) ++
        (if d.prior.sameLimitWithinThreeYears || d.prior.furtherAcquisitionNoticed then [⟨"s. 115", "s. 115 relief covers acquisitions of voting shares or of an interest in a combination. It was not applied to this mixed deal, because the asset leg is not covered. If the asset leg is not notifiable on its own, consider the share leg separately."⟩] else [])
    | _ => []
  let w2 : List Note := [⟨"s. 113.1", "anti-avoidance: if the transaction is designed to avoid Part IX, ss. 114–123.1 apply to its substance. Not assessed here."⟩]
  w1 ++ w3 ++ w2

def check (cfg : Config) (d : Deal) : Result :=
  let ps := partySizeMet cfg d.parties
  let ts := transactionSizeMet cfg d.tx
  let ex := exemptionsFound d
  let rel := priorComplianceRelief d
  let notifiable := ps && ts && ex.isEmpty && rel.isNone
  let n1 : Note := if ps then ⟨"s. 109(1)", "party-size threshold exceeded"⟩
    else ⟨"s. 109(1)", "party-size threshold not exceeded: Part IX does not apply"⟩
  let n2 : Note := if ts then ⟨"s. 110", "transaction-size (and any shareholding) test met"⟩
    else ⟨"s. 110", "transaction falls outside s. 110(2)–(6)"⟩
  { partySizeMet := ps, transactionSizeMet := ts, exemptions := ex, s115Relief := rel,
    notifiable := notifiable, notes := [n1, n2] ++ warnings d }

/-! ## After notification -/

/-- s. 119: a filing lapses if the transaction is not completed within one year
after the notice is given and the information supplied (or a longer period the
Commissioner specifies); s. 114 then applies as if no notice had been given or
information supplied. `noticeAndInfoGiven` is the day by which both had been
done: if the information came after the notice, enter the day the information
was supplied. Returns true if the filing still covers a completion on
`completion`. A `longerUntil` date that falls before the year ends is ignored,
because the Commissioner can only lengthen the year. The last day of either
period is moved to the next day that is not
a holiday (s. 108(3), Interpretation Act s. 26); pass your holidays in `cal`. -/
def noticeStillEffective (noticeAndInfoGiven completion : Date) (longerUntil : Option Date := none)
    (cal : Waiting.Calendar := {}) : Bool :=
  let oneYear := noticeAndInfoGiven.addYears 1
  let limit := match longerUntil with
    | some d => if oneYear.lt d then d else oneYear
    | none => oneYear
  completion.le (Waiting.firstNonHolidayFrom cal limit)

/-- s. 123.1(1)(d): the maximum administrative monetary penalty for completing
before the waiting period ends, $10,000 for each day of non-compliance. -/
def maxAMP (daysOfNonCompliance : Nat) : CAD := 10000 * daysOfNonCompliance

end CanadaMergers.CompetitionAct.PartIX
