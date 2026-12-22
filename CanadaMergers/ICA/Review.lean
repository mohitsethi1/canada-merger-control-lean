import CanadaMergers.Common.Basic
import CanadaMergers.Common.Judgment
import CanadaMergers.ICA.Thresholds
import CanadaMergers.ICA.Status
import CanadaMergers.ICA.Control

/-!
# Investment Canada Act — notification or review (ss. 10–17)

Given the investor, the target and the values, decides whether an investment
is outside the Act, exempt, subject to notification (Part III, s. 11) or
reviewable for net benefit (Part IV, s. 14 as limited by ss. 14.1, 14.11),
and whether it may be implemented before review (s. 16).

Order of the tests:
1. Investor is a Canadian: Parts III, IV and IV.1 deal only with investments
   by non-Canadians.
2. s. 10(1) exemptions: everything except Part IV.1 is excluded.
3. Investment to establish a new Canadian business: notification, s. 11(a)
   (s. 15 may still make it reviewable).
4. Acquisition of control (s. 28(1)): reviewable if s. 14 and its limits say
   so; otherwise notification, s. 11(b). s. 10(1.1) excludes Part IV only.

Part IV.1 (national security) can apply to any investment by a non-Canadian
described in s. 25.1, including minority investments, whatever the result
here, unless s. 10(2) applies. See `NationalSecurity`.
-/

namespace CanadaMergers.ICA

open CanadaMergers

/-- s. 10(1): exemptions from the Act other than Part IV.1. Each flag stands for
the facts of its paragraph; read the paragraph before setting it. -/
structure S10Exemptions where
  /-- (a) trader or dealer in securities, ordinary course -/
  a_securitiesDealer : Bool := false
  /-- (b) venture capital, ordinary course, on terms not inconsistent with those
  fixed by the Minister -/
  b_ventureCapital : Bool := false
  /-- (c) realization of security for a loan, subject to approval under the
  Bank Act, Cooperative Credit Associations Act, Insurance Companies Act or
  Trust and Loan Companies Act -/
  c_realizationOfSecurityApproved : Bool := false
  /-- (d) to facilitate financing, with divestiture within two years (or a longer
  period approved by the Minister); s. 10(3) if the condition is not met -/
  d_financing : Bool := false
  /-- (e) amalgamation, merger, consolidation or corporate reorganization after
  which the ultimate control in fact through voting interests is unchanged -/
  e_reorganization : Bool := false
  /-- (f) business carried on by a Crown agent or Crown corporation -/
  f_crown : Bool := false
  /-- (g) business carried on by a corporation exempt under Income Tax Act
  s. 149(1)(d) -/
  g_taxExemptCorporation : Bool := false
  /-- (h) a transaction to which Part XII.01 of the Bank Act applies -/
  h_bankActXII01 : Bool := false
  /-- (i) involuntary acquisition on devolution of an estate or by operation of
  law -/
  i_involuntary : Bool := false
  /-- (j) by certain insurance companies, on the stated conditions -/
  j_insurance : Bool := false
  /-- (k) revenue generated from farming on real property acquired in the same
  transaction -/
  k_farming : Bool := false
  deriving Repr

def S10Exemptions.found (e : S10Exemptions) : List Note :=
  let item (b : Bool) (c t : String) : List Note := if b then [⟨c, t⟩] else []
  item e.a_securitiesDealer "s. 10(1)(a)" "securities trader or dealer, ordinary course" ++
  item e.b_ventureCapital "s. 10(1)(b)" "venture capital, ordinary course" ++
  item e.c_realizationOfSecurityApproved "s. 10(1)(c)" "realization of security, subject to financial-institution approval" ++
  item e.d_financing "s. 10(1)(d)" "to facilitate financing, divest within two years (s. 10(3))" ++
  item e.e_reorganization "s. 10(1)(e)" "reorganization with ultimate control unchanged" ++
  item e.f_crown "s. 10(1)(f)" "business of a Crown agent or Crown corporation" ++
  item e.g_taxExemptCorporation "s. 10(1)(g)" "corporation exempt under ITA s. 149(1)(d)" ++
  item e.h_bankActXII01 "s. 10(1)(h)" "Bank Act Part XII.01 transaction" ++
  item e.i_involuntary "s. 10(1)(i)" "involuntary acquisition" ++
  item e.j_insurance "s. 10(1)(j)" "insurance company acquisition, on conditions" ++
  item e.k_farming "s. 10(1)(k)" "farming on real property acquired"

/-- The investment. -/
inductive Investment where
  /-- s. 11(a): to establish a new Canadian business -/
  | establishNew
  /-- s. 11(b), s. 14(1): to acquire control of a Canadian business in a
  manner described in s. 28(1) -/
  | acquireControl (manner : Manner)
  /-- s. 25.1(c) only: to acquire, in whole or in part, or establish an entity
  with operations in Canada, without acquiring control of a Canadian
  business (for example a minority investment) -/
  | otherPartIV1Only
  deriving Repr

structure Target where
  /-- s. 14.1(6) "cultural business" (paragraphs (a)–(e)). For an activity in
  paragraphs (a) to (d) (books, magazines, periodicals, newspapers, film, video,
  music), set `prescribedCulturalActivity` too, because s. 15 can then apply
  below the limit. Paragraph (e) (broadcasting) is not in Schedule IV. -/
  culturalBusiness : Bool := false
  /-- s. 15(a) and Investment Canada Regulations, Schedule IV: a prescribed
  specific type of business activity related to Canada's cultural heritage or
  national identity. The Schedule IV activities are taken to be those in
  paragraphs (a) to (d) of "cultural business", so this flag alone brings in the
  cultural business limits (CHOICES.md, item 19). Do not set either flag for a
  business whose sole activity is printing or typesetting (paragraph (a) leaves
  it out). -/
  prescribedCulturalActivity : Bool := false
  /-- s. 14.1(6) "controlled by a WTO investor", immediately before
  implementation: a WTO investor has ultimate direct or indirect control in fact
  through voting interests, or owns all or substantially all of the assets used in
  the business. The s. 28(2) control rules are not the test. -/
  controlledByWTOInvestor : Bool := false
  /-- s. 14.11(6) "controlled by a trade agreement investor", immediately before
  implementation: the same test for a trade agreement investor. If the controller
  is both kinds of investor, set both flags. -/
  controlledByTradeAgreementInvestor : Bool := false
  deriving Repr

/-- A cultural business for the review limits (ss. 14.1(5), 14.11(5)). -/
def Target.isCultural (t : Target) : Bool :=
  t.culturalBusiness || t.prescribedCulturalActivity

structure Values where
  /-- Regulations s. 3.1: asset value (for s. 14(3) and s. 14.1(1.1)). For an
  indirect acquisition (s. 28(1)(d)(ii)) the limit is tested on
  `canadianAssets` instead (s. 14(3)(b), (4)). -/
  assetValue : CAD
  /-- Regulations ss. 3.3–3.5: enterprise value (for ss. 14.1(1), 14.11(1), (2)) -/
  enterpriseValue : Option CAD := none
  /-- s. 14(2), for s. 28(1)(d)(ii): value of the assets of the entity carrying
  on the Canadian business and all other entities in Canada whose control is
  acquired. If this or `allAssets` is left out, `check` asks for both, unless the
  limit does not depend on them (ss. 14.1(4), 14.11(2)). -/
  canadianAssets : Option CAD := none
  /-- s. 14(2): value of the assets of all entities whose control is acquired in
  the transaction -/
  allAssets : Option CAD := none
  deriving Repr

structure Case where
  investor : InvestorProfile
  investment : Investment
  target : Target := {}
  /-- Fill this in for every acquisition of control. If it is left out, the
  asset value is taken as $0, so a direct acquisition tested on asset value
  comes back as notifiable instead of asking for the figure. -/
  values : Values := ⟨0, none, none, none⟩
  s10 : S10Exemptions := {}
  /-- s. 10(1.1): realization of security not subject to financial-institution
  approval (Part IV does not apply) -/
  s10_1_1 : Bool := false
  /-- s. 10(2): exemptions from Part IV.1 (paragraphs (a)–(e)). Paragraphs
  (a), (c) and (d) repeat s. 10(1)(c), (f) and (h) word for word, so those
  flags turn Part IV.1 off by themselves. Set this for s. 10(2)(b) or (e),
  which add a financial-institution approval condition to s. 10(1)(e), (j).
  Facts within s. 10(2)(b) or (e) are also within s. 10(1)(e) or (j), so this
  flag alone gives `exempt`. -/
  s10_2 : Bool := false
  /-- s. 16(2)(a): the Minister has sent an undue-hardship notice -/
  hardshipNotice : Bool := false
  deriving Repr

inductive Outcome where
  /-- the investor is a Canadian; Parts III and IV do not apply -/
  | notApplicable
  /-- s. 10(1): the Act, other than Part IV.1, does not apply -/
  | exempt
  /-- s. 11: subject to notification (s. 12: notice before implementation or
  within 30 days after) -/
  | notifiable
  /-- s. 14: reviewable for net benefit -/
  | reviewable
  /-- Part IV.1 only (s. 25.1(c)); no notification or review under Parts III, IV -/
  | partIV1Only
  /-- an input needed for the answer is missing -/
  | needsInput (what : String)
  deriving Repr, BEq

structure Result where
  outcome : Outcome
  /-- s. 16(1): may not be implemented until the Minister is satisfied or
  deemed satisfied -/
  preClosingBar : Bool := false
  /-- s. 15: a notifiable investment that may be ordered reviewed (cultural
  heritage or national identity) within 45 days after the s. 13(1)(a) certified
  date -/
  s15Possible : Bool := false
  /-- Part IV.1 can apply -/
  partIV1Applies : Bool := true
  /-- the provision that set the threshold, and the amount -/
  threshold : Option (String × CAD) := none
  notes : List Note := []
  deriving Repr

/-- s. 14(1): which paragraph a manner falls under. Returns "a", "b", "c" or
"d". -/
def s14Paragraph (m : Manner) (v : Values) : Option String :=
  match m with
  | .a | .b | .c => some "a"
  | .dI => some "b"
  | .dII =>
    match v.canadianAssets, v.allAssets with
    | some ca, some aa => if ca * 2 > aa then some "c" else some "d"   -- s. 14(2)
    | _, _ => none

/-- The limit that applies, as (citation, kind, amount), where kind is
"asset" or "enterprise", or a not-reviewable result. -/
inductive Limit where
  | assetValue (cite : String) (amount : CAD)
  | enterpriseValue (cite : String) (amount : CAD)
  | notReviewable (cite : String)
  deriving Repr

def applicableLimit (inv : InvestorProfile) (t : Target) (para : String) (amounts : AnnualAmounts) : Limit :=
  if t.isCultural then
    -- ss. 14.1(5), 14.11(5): those sections do not apply to a cultural business
    if para == "d" then .assetValue "s. 14(4) (cultural business: ss. 14.1(5), 14.11(5))" indirectLimit
    else .assetValue "s. 14(3) (cultural business: ss. 14.1(5), 14.11(5))" directLimit
  else if para == "c" || para == "d" then
    -- indirect acquisitions
    if inv.wto || t.controlledByWTOInvestor then .notReviewable "s. 14.1(4)"
    else if !inv.soe && (inv.tradeAgreement || t.controlledByTradeAgreementInvestor) then
      .enterpriseValue "s. 14.11(2)" amounts.tradeAgreement
    else if para == "d" then .assetValue "s. 14(4)" indirectLimit
    else .assetValue "s. 14(3)" directLimit
  else
    -- direct acquisitions (s. 14(1)(a), (b))
    if !inv.soe && (inv.tradeAgreement || t.controlledByTradeAgreementInvestor) then
      .enterpriseValue "s. 14.11(1)" amounts.tradeAgreement
    else if inv.soe && (inv.wto || t.controlledByWTOInvestor) then
      .assetValue "s. 14.1(1.1)" amounts.wtoSOE
    else if inv.wto || t.controlledByWTOInvestor then
      .enterpriseValue "s. 14.1(1)" amounts.wto
    else .assetValue "s. 14(3)" directLimit

/-- The full test. `amounts` are the annual amounts for the year in which the
investment is implemented (see `annualAmounts`). -/
def check (c : Case) (amounts : AnnualAmounts) : Result :=
  let s10_2Same := c.s10.c_realizationOfSecurityApproved || c.s10.f_crown || c.s10.h_bankActXII01
  let pIV1 := !c.s10_2 && !s10_2Same && (!c.investor.canadian || c.investor.notCanadianS26_2_11)
  let s15 := c.target.prescribedCulturalActivity
  let warn : List Note :=
    (if c.investor.tradeAgreement && !c.investor.wto then
      [⟨"ss. 14.1(6), 14.11(6)", "the investor is flagged as a trade agreement investor but not a WTO investor. If it is also a WTO investor, set both flags: s. 14.1(4) and s. 14.1(1.1) turn on WTO status."⟩] else []) ++
    (if c.target.controlledByTradeAgreementInvestor && !c.target.controlledByWTOInvestor then
      [⟨"ss. 14.1(6), 14.11(6)", "the target is flagged as controlled by a trade agreement investor but not by a WTO investor. If that controller is also a WTO investor, set both flags."⟩] else [])
  let deemed := c.investor.deemedCanadianS26_3 && !c.target.prescribedCulturalActivity
  if c.investor.canadian then
    { outcome := .notApplicable, partIV1Applies := pIV1,
      notes := [if c.investor.notCanadianS26_2_11 then ⟨"s. 26(2.11)", "not a Canadian for Part IV.1 only; Parts III and IV do not apply"⟩
        else ⟨"s. 3, ss. 11, 14, 25.1", "Parts III, IV and IV.1 apply to investments by non-Canadians"⟩] }
  else if !(c.s10.found.isEmpty) || c.s10_2 then
    { outcome := .exempt, partIV1Applies := pIV1,
      notes := c.s10.found ++
        (if s10_2Same then [⟨"s. 10(2)", "the same facts also take the investment outside Part IV.1"⟩] else []) ++
        (if c.s10_2 then [⟨"s. 10(2)(b), (e)", "outside Part IV.1; the same facts are within s. 10(1)(e) or (j), so the rest of the Act does not apply either"⟩] else []) }
  else if deemed && (match c.investment with | .acquireControl _ => true | _ => false) then
    { outcome := .notApplicable, partIV1Applies := pIV1,
      notes := [⟨"s. 26(3)", "deemed a Canadian for an investment described in s. 14(1): no notification or review"⟩,
                ⟨"s. 26(3.1)", "the deeming does not apply for Part IV.1, which can still apply"⟩] }
  else match c.investment with
  | .otherPartIV1Only =>
    { outcome := .partIV1Only, partIV1Applies := pIV1,
      notes := [⟨"s. 25.1(c)", "no acquisition of control: Part IV.1 only"⟩] }
  | .establishNew =>
    { outcome := .notifiable, s15Possible := s15, partIV1Applies := pIV1,
      notes := [⟨"s. 11(a)", "establishing a new Canadian business is notifiable"⟩] }
  | .acquireControl m =>
    let notify (extra : List Note) : Result :=
      { outcome := .notifiable, s15Possible := s15, partIV1Applies := pIV1,
        notes := extra ++ [⟨"s. 11(b), s. 12", "notifiable: notice before implementation or within 30 days after"⟩] }
    -- s. 15 is in Part IV, so s. 10(1.1) switches it off too.
    if c.s10_1_1 then
      { notify (warn ++ [⟨"s. 10(1.1)", "Part IV, including s. 15, does not apply (realization of security)"⟩]) with s15Possible := false }
    else
    -- ss. 14.1(4) and 14.11(2) treat s. 14(1)(c) and (d) alike, so the s. 14(2)
    -- split is not needed for an indirect acquisition within either of them.
    let noSplit := m == .dII && !c.target.isCultural &&
      (c.investor.wto || c.target.controlledByWTOInvestor ||
        (!c.investor.soe && (c.investor.tradeAgreement || c.target.controlledByTradeAgreementInvestor)))
    let para? := if noSplit then some "d" else s14Paragraph m c.values
    match para? with
    | none => { outcome := .needsInput "s. 14(2): Canadian assets and all assets acquired", partIV1Applies := pIV1, notes := warn }
    | some para =>
      let reviewable (cite : String) (amt : CAD) : Result :=
        let bar := !(m == .dII) && !c.hardshipNotice
        let closing : List Note :=
          if m == .dII then [⟨"s. 16(2)(b), s. 17(2)(b)", "indirect acquisition: may be implemented first; application within 30 days after"⟩]
          else if c.hardshipNotice then [⟨"s. 16(2)(a), s. 17(2)(b)", "hardship notice: may be implemented first; application within 30 days after"⟩]
          else [⟨"s. 16(1)", "may not be implemented unless the Minister is satisfied, or is deemed to be satisfied, that it is likely to be of net benefit to Canada"⟩]
        { outcome := .reviewable, preClosingBar := bar, partIV1Applies := pIV1,
          threshold := some (cite, amt),
          notes := warn ++ [⟨cite, s!"reviewable: value at or above {amt}"⟩] ++ closing }
      -- s. 14(3)(b) and (4): for a s. 28(1)(d)(ii) acquisition the limit is
      -- tested on the assets of the entities in Canada whose control is
      -- acquired, not on the worldwide total used for the s. 14(2) split.
      let limitValue : CAD := if m == .dII then c.values.canadianAssets.getD c.values.assetValue else c.values.assetValue
      match applicableLimit c.investor c.target para amounts with
      | .notReviewable cite => notify (warn ++ [⟨cite, "indirect acquisition by or from a WTO investor is not reviewable"⟩])
      | .assetValue cite amt =>
        if limitValue ≥ amt then reviewable cite amt
        else notify (warn ++ [⟨cite, s!"asset value below {amt}"⟩])
      | .enterpriseValue cite amt =>
        match c.values.enterpriseValue with
        | none => { outcome := .needsInput s!"{cite}: enterprise value (Regulations ss. 3.3-3.5)", partIV1Applies := pIV1, notes := warn }
        | some ev =>
          if ev ≥ amt then reviewable cite amt
          else notify (warn ++ [⟨cite, s!"enterprise value below {amt}"⟩])

/-- Convenience: check against the confirmed amounts for a year. For a year with
none, it asks for the annual amounts only where one of them sets the limit. -/
def checkForYear (c : Case) (year : Nat) : Result :=
  match annualAmounts year with
  | some a => check c a
  | none =>
    -- With the annual amounts at $0, a threshold of $0 means that an annual amount
    -- sets the limit (the limits in s. 14(3) and (4) are $5M and $50M). Any other
    -- result does not depend on the annual amounts.
    let r := check c { wto := 0, wtoSOE := 0, tradeAgreement := 0 }
    let usesAnnualAmount := match r.threshold with
      | some (_, amt) => amt == 0
      | none => false
    if usesAnnualAmount then
      { outcome := .needsInput s!"annual amounts for {year} (not included in this library)",
        partIV1Applies := r.partIV1Applies }
    else r

end CanadaMergers.ICA
