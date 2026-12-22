import CanadaMergers.Common.Basic

/-!
# Investment Canada Act — review thresholds

Fixed limits from the Act, and the annual amounts the Minister determines
under ss. 14.1(2) and 14.11(3) and publishes in the Canada Gazette
(ss. 14.1(3), 14.11(4)). Sources are listed in source/annual-figures.md.
-/

namespace CanadaMergers.ICA

open CanadaMergers

/-- s. 14(3): asset-value limit for direct acquisitions (and indirect
acquisitions meeting s. 14(2)) that are not covered by s. 14.1 or 14.11,
and for cultural businesses (ss. 14.1(5), 14.11(5)). "five million dollars or
more". -/
def directLimit : CAD := 5 * million

/-- s. 14(4): asset-value limit for indirect acquisitions under s. 14(1)(d).
"fifty million dollars or more". -/
def indirectLimit : CAD := 50 * million

/-- The three annual amounts. -/
structure AnnualAmounts where
  /-- s. 14.1(1)(e), (2): WTO investors (not state-owned enterprises),
  enterprise value -/
  wto : CAD
  /-- s. 14.1(1.1), (2): WTO investors that are state-owned enterprises,
  asset value -/
  wtoSOE : CAD
  /-- s. 14.11(1)(b), (3): trade agreement investors (not state-owned
  enterprises), enterprise value -/
  tradeAgreement : CAD
  deriving Repr

/-- Amounts confirmed from the Canada Gazette.

- 2026: Canada Gazette, Part I, Vol. 160, No. 4, January 24, 2026,
  "INVESTMENT CANADA ACT — Amounts for the year 2026": $1.452 billion
  (s. 14.1(1) and (2)), $578 million (s. 14.1(1.1) and (2)), $2.179 billion
  (s. 14.11(1), (2) and (3)).
- 2025: Canada Gazette, Part I, Vol. 159, No. 2, January 11, 2025,
  "INVESTMENT CANADA ACT — Amounts for the year 2025": $1.386 billion,
  $551 million, $2.079 billion.

Other years are not included; pass your own `AnnualAmounts`. -/
def annualAmounts : Nat → Option AnnualAmounts
  | 2025 => some { wto := 1386 * million, wtoSOE := 551 * million, tradeAgreement := 2079 * million }
  | 2026 => some { wto := 1452 * million, wtoSOE := 578 * million, tradeAgreement := 2179 * million }
  | _ => none

/-- s. 40(2)(d): penalty for contravention, not more than $10,000 for each
day of the contravention. (Kept as a named amount; see also s. 40(2.1).) -/
def dailyPenaltyCap : CAD := 10000

end CanadaMergers.ICA
