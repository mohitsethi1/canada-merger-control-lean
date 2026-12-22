import CanadaMergers.Common.Basic
import CanadaMergers.Common.Date

/-!
# Notifiable Transactions Regulations (SOR/87-348)

How the asset and revenue figures used by Competition Act ss. 109 and 110
are measured. Source: SOR/87-348, current to 2026-11-29, last amended
2010-02-02 (source/notifiable-transactions-regulations.md).

The regulations mostly say *which* financial statements to use and *what*
to deduct. Reading the statements is your job; these helpers apply the
arithmetic and the date windows.
-/

namespace CanadaMergers.CompetitionAct.NTR

open CanadaMergers

/-! ## Reference date, s. 2 -/

/-- Which kind of proposed transaction, for the reference-date rule. -/
inductive TxForm where
  /-- Competition Act s. 110(4) -/
  | amalgamation
  /-- Competition Act s. 110(2), (3), (5) or (6) -/
  | other
  deriving Repr, DecidableEq

/-- s. 2 "reference date":
(a) if the Commissioner is notified under s. 114 of the Act, the date the
Commissioner receives the notification;
(b) otherwise, (i) for an amalgamation, the 30th day preceding the day the
articles of amalgamation are filed, and (ii) for any other transaction, the
30th day preceding the day beneficial ownership of property forming part of
the subject-matter of the transaction is to be transferred.

`keyDate` is the filing date (amalgamation) or the transfer date (other). -/
def referenceDate (notificationReceived : Option Date) (_form : TxForm) (keyDate : Date) : Date :=
  match notificationReceived with
  | some d => d
  | none => keyDate.subDays 30

/-! ## Which statements may be used, ss. 6, 7, 12, 13 -/

/-- ss. 6–7: assets are measured as of the last day of the period covered by
the most recent audited financial statements, and revenues for the annual
period ended on that day, where that day is not more than 15 months before
the reference date. Returns whether a statement period ending on
`periodEnd` may be used. -/
def auditedStatementsUsable (periodEnd referenceDate : Date) : Bool :=
  (referenceDate.subMonths 15).le periodEnd && periodEnd.le referenceDate

/-- ss. 12(1)(b), 13(1)(b): where the figures cannot reasonably be determined
from audited statements, the person's books may be used as of a date (or for
an annual period ending on a day) within three months before the reference
date. The reference date itself is not counted (Interpretation Act
s. 28(b)). -/
def booksDateUsable (asOf referenceDate : Date) : Bool :=
  (referenceDate.subMonths 3).le asOf && asOf.lt referenceDate

/-! ## Assets, s. 4 -/

/-- Inputs for one person's assets in Canada, in Canadian dollars at the
Bank of Canada rate on the determination date (s. 4(3)–(4)). -/
structure AssetFigures where
  /-- assets in Canada as stated in the statements (s. 8(2), s. 10), before
  the deductions below -/
  statedAssetsInCanada : CAD
  /-- s. 4(1)(a): duplication arising from transactions between affiliates -/
  affiliateDuplication : CAD := 0
  /-- s. 4(1)(b): duplication arising from an ownership interest of one person
  in another, whether or not affiliated -/
  ownershipDuplication : CAD := 0
  /-- s. 4(1)(c): any amount provided for depreciation or diminution of
  value not already netted in `statedAssetsInCanada` -/
  depreciation : CAD := 0
  /-- s. 14: adjustments for later transactions or events (write-downs,
  dispositions, acquisitions, reorganizations) -/
  laterAdditions : CAD := 0
  laterReductions : CAD := 0
  deriving Repr

/-- s. 4(1)–(2) and s. 14: deduct the listed amounts; no deduction for
liabilities or encumbrances. (Natural-number subtraction: the result is
never below zero.) -/
def AssetFigures.value (a : AssetFigures) : CAD :=
  a.statedAssetsInCanada + a.laterAdditions
    - a.affiliateDuplication - a.ownershipDuplication - a.depreciation - a.laterReductions

/-! ## Gross revenues, s. 5 -/

structure RevenueFigures where
  /-- s. 5(1)(a): from the sale or lease of goods (only amounts properly
  included in revenue under the accounting principles in s. 3(a)) -/
  goods : CAD
  /-- s. 5(1)(b): from the rendering of services -/
  services : CAD := 0
  /-- s. 5(2): duplication arising from transactions between affiliates -/
  affiliateDuplication : CAD := 0
  laterAdditions : CAD := 0
  laterReductions : CAD := 0
  deriving Repr

/-- s. 5(1)–(2), s. 14: aggregate goods and services, with no deduction for
expenses, less affiliate duplication. -/
def RevenueFigures.value (r : RevenueFigures) : CAD :=
  r.goods + r.services + r.laterAdditions - r.affiliateDuplication - r.laterReductions

/-! ## Aggregation for the parties, ss. 8, 9, 9.1, 9.2 -/

/-- ss. 8(1), 9(1), 9.1(1), 9.2(1): sum the figures of each party (or
amalgamating corporation) and each affiliate. -/
def sumCAD (xs : List CAD) : CAD := xs.foldl (· + ·) 0

def aggregateAssets (xs : List AssetFigures) : CAD := sumCAD (xs.map AssetFigures.value)

def aggregateRevenues (xs : List RevenueFigures) : CAD := sumCAD (xs.map RevenueFigures.value)

/-! ## Exemption for asset securitization, s. 15 -/

/-- s. 15(1)–(2), read with the definition "asset securitization
transaction" in s. 2. Whether the transaction meets that definition is an
input (`isAssetSecuritization`): the definition turns on who services the
financial assets and on the 10% ownership tests in s. 2.

- (1) an acquisition of financial assets undertaken to give effect to an
  asset securitization transaction is exempt;
- (2) an acquisition of other assets undertaken to give effect to one is
  exempt unless any person would acquire all or substantially all of the
  non-financial assets of a business or operating segment of a business
  carried on by the person disposing of them. -/
def securitizationExempt (isAssetSecuritization : Bool) (onlyFinancialAssets : Bool)
    (acquiresSubstantiallyAllNonFinancialAssetsOfBusiness : Bool) : Bool :=
  isAssetSecuritization &&
    (onlyFinancialAssets || !acquiresSubstantiallyAllNonFinancialAssetsOfBusiness)

end CanadaMergers.CompetitionAct.NTR
