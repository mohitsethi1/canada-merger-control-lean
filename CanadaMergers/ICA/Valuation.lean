import CanadaMergers.Common.Basic
import CanadaMergers.Common.Date

/-!
# Investment Canada Regulations (SOR/85-611) — asset value and enterprise value

- s. 3.1: asset value (for s. 14 and s. 14.1(1.1) of the Act), from the
  audited financial statements for the fiscal year immediately preceding
  implementation.
- s. 3.3: enterprise value, publicly traded entity.
- s. 3.4: enterprise value, entity not publicly traded.
- s. 3.5: enterprise value, acquisition of assets.

All amounts are in Canadian dollars (ss. 3.1(7), 3.3(4), 3.4(7), 3.5(4));
convert foreign amounts first, at the Bank of Canada rates the sections name
(ss. 3.1(8), 3.3(5), 3.4(8), 3.5(5)). Natural-number subtraction stops at
zero, so an enterprise value never goes below $0.
-/

namespace CanadaMergers.ICA.Valuation

open CanadaMergers

/-! ## s. 3.1 — asset value -/

/-- s. 3.1(1.1)–(4): the inputs. -/
structure AssetValueInput where
  /-- s. 3.1(1.1): total assets acquired, or total assets of the entity, per
  its audited financial statements; s. 3.1(2), (3): the consolidated total for
  all entities whose control is acquired (for (3), entities inside and
  outside Canada) -/
  consolidatedTotal : Option CAD := none
  /-- s. 3.1(4): where consolidated statements are not available, each
  entity's total assets -/
  perEntityTotals : List CAD := []
  /-- s. 3.1(4)(a): amounts representing ownership interests in other entities
  whose control is acquired -/
  ownershipInterestAmounts : CAD := 0
  /-- s. 3.1(4)(b): duplication from transactions between those entities -/
  intercompanyDuplication : CAD := 0
  deriving Repr

def assetValue (i : AssetValueInput) : CAD :=
  match i.consolidatedTotal with
  | some t => t
  | none => i.perEntityTotals.foldl (· + ·) 0 - i.ownershipInterestAmounts - i.intercompanyDuplication

/-! ## s. 3.3 — publicly traded entity -/

/-- One class of equity securities (s. 3.3(2)(a)). Prices are in whole cents. An
average price rarely comes out to a whole cent, so if the result is close to a
limit, work out the exact figure by hand. -/
inductive EquityClass where
  /-- s. 3.3(2)(a)(i): listed; average daily number outstanding during the
  trading period × average daily closing price on the principal market during
  the trading period -/
  | listed (avgOutstanding : Nat) (avgClosingPriceCents : Nat)
  /-- s. 3.3(2)(a)(ii): not listed; fair market value as determined in good
  faith by the authorized body of the non-Canadian -/
  | unlisted (fairMarketValue : CAD)
  deriving Repr

def EquityClass.value : EquityClass → CAD
  | .listed n p => n * p / 100
  | .unlisted v => v

structure PublicInput where
  classes : List EquityClass
  /-- s. 3.3(2)(b): total liabilities other than operating liabilities, from the
  most recent quarterly financial statements released before filing (or before
  implementation, where no filing precedes it) -/
  nonOperatingLiabilities : CAD
  /-- s. 3.3(2)(c): cash and cash equivalents from the same statements -/
  cash : CAD
  deriving Repr

def marketCapitalization (i : PublicInput) : CAD :=
  i.classes.foldl (fun acc c => acc + c.value) 0

/-- s. 3.3(1): market capitalization + liabilities − cash and cash
equivalents. -/
def enterpriseValuePublic (i : PublicInput) : CAD :=
  marketCapitalization i + i.nonOperatingLiabilities - i.cash

/-- s. 2 "trading period": the most recent 20 days of trading before the first
day of the month immediately preceding (a) the month in which the complete
notice or complete application is filed, if it is filed before implementation,
or (b) in all other cases, the month of implementation. Enter the date that
applies. This returns that first day; the trading period is the 20 trading days
before it. -/
def tradingPeriodCutoff (filingOrImplementation : Date) : Date :=
  if filingOrImplementation.m == 1 then (⟨filingOrImplementation.y - 1, 12, 1⟩ : Date)
  else (⟨filingOrImplementation.y, filingOrImplementation.m - 1, 1⟩ : Date)

/-! ## s. 3.4 — entity not publicly traded -/

structure PrivateInput where
  /-- s. 3.4(2): whether the non-Canadian itself is acquiring 100% of the voting
  interests. False if other investors are buying some of them. -/
  acquiringAll : Bool
  /-- s. 3.4(2)(a), (2)(b)(i): consideration payable by the non-Canadian, per the
  transaction documents -/
  investorConsideration : CAD
  /-- s. 3.4(2)(b)(ii): consideration payable by other investors. If
  `acquiringAll` is false, fill in this, `remainderFairMarketValue`, or both, as
  the facts require. Each is taken as $0 if left out, so the enterprise value
  comes out too low and a reviewable investment can come back as notifiable. -/
  otherInvestorsConsideration : CAD := 0
  /-- s. 3.4(2)(b)(iii): fair market value of the voting interests not being
  acquired by the non-Canadian or by the other investors. Taken as $0 if left
  out; see `otherInvestorsConsideration`. -/
  remainderFairMarketValue : CAD := 0
  /-- s. 3.4(3)(b): fair market value of consideration not yet quantified -/
  unquantifiedFairMarketValue : CAD := 0
  /-- s. 3.4(4): not at arm's length, or no or nominal consideration: fair
  market value of the Canadian business instead -/
  nonArmsLengthFairMarketValue : Option CAD := none
  /-- s. 3.4(5): total liabilities other than operating liabilities, from the most
  recent quarterly financial statements released before filing (or before
  implementation, where no filing precedes it) -/
  nonOperatingLiabilities : CAD
  /-- s. 3.4(6): cash and cash equivalents from the same statements -/
  cash : CAD
  deriving Repr

/-- s. 3.4(2)–(4): total acquisition value. -/
def totalAcquisitionValue (i : PrivateInput) : CAD :=
  match i.nonArmsLengthFairMarketValue with
  | some v => v
  | none =>
    let base := if i.acquiringAll then i.investorConsideration
      else i.investorConsideration + i.otherInvestorsConsideration + i.remainderFairMarketValue
    base + i.unquantifiedFairMarketValue

/-- s. 3.4(1): total acquisition value + liabilities − cash and cash
equivalents. -/
def enterpriseValuePrivate (i : PrivateInput) : CAD :=
  totalAcquisitionValue i + i.nonOperatingLiabilities - i.cash

/-! ## s. 3.5 — acquisition of assets -/

structure AssetDealInput where
  /-- s. 3.5(2)(a): consideration payable, per the transaction documents. Under
  s. 3.5(3), where the parties are not at arm's length, or no or only nominal
  consideration is payable, enter the fair market value of the Canadian
  business instead. -/
  consideration : CAD
  /-- s. 3.5(2)(b): liabilities, other than operating liabilities, assumed -/
  assumedNonOperatingLiabilities : CAD
  /-- s. 3.5(2)(c): cash and cash equivalents transferred -/
  cashTransferred : CAD
  deriving Repr

/-- s. 3.5(1). -/
def enterpriseValueAssets (i : AssetDealInput) : CAD :=
  i.consideration + i.assumedNonOperatingLiabilities - i.cashTransferred

end CanadaMergers.ICA.Valuation
