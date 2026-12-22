import CanadaMergers.Common.Basic

/-!
# Competition Act — dollar thresholds for Part IX

Sources: Competition Act ss. 109(1), 110(7)–(9)
(source/competition-act-part-IX.md); annual figures in
source/annual-figures.md.
-/

namespace CanadaMergers.CompetitionAct

open CanadaMergers

/-- s. 109(1)(a)–(b): party-size threshold, $400,000,000 "or such greater
amount as may be prescribed". The Notifiable Transactions Regulations
(current to 2026-11-29) prescribe no greater amount. -/
def partySizeThreshold : CAD := 400 * million

/-- s. 110(7)–(8): transaction-size threshold for a given year, for the years
listed below.

- 2021: $93,000,000. Canada Gazette, Part I, Vol. 155, No. 7, 13 Feb 2021
  ("I hereby determine that the amount for the year 2021, for the purposes of
  any of subsections 110(2) to (6) of the Competition Act, is 93 million
  dollars").
- 2026: $93,000,000. Competition Bureau news release, 2 March 2026,
  "Pre-merger Competition Bureau notification threshold to remain at $93M in
  2026" ("The pre-merger notification threshold will remain at $93 million in
  2026, following a decision by the Minister of Industry."). No 2026 Gazette
  notice was found.

2022–2025 are not built in. The Bureau announced that the amount stayed at
$93M for 2022, 2023 and 2024 (see source/annual-figures.md). No 2025 release
was found. The 2026 release says the threshold "will remain" at $93M
and that an unadjusted threshold "remains the same as the threshold in the
previous year", which implies $93M for 2025, but that is an inference.
Pass the amount explicitly (see `PartIX.Config`) for those years.

For a year after the last confirmed one, s. 110(8)(b)(ii) keeps the previous
year's amount until the Minister publishes a new one; see
`PartIX.Config.carriedForward`. -/
def transactionSizeThreshold (year : Nat) : Option CAD :=
  if year == 2021 then some (93 * million)
  else if year == 2026 then some (93 * million)
  else none

/-- Filing fee for a notification or an ARC request from 1 April 2026:
$90,198.19 (Competition Bureau news release, 27 March 2026). Stored in cents.
The fee is set outside the Act and regulations copied here; it is
recorded for reference only. On 3 December 2026 the Bureau proposed replacing
it from 1 April 2027 with $50,000 (non-complex) and $160,000 (complex); that
is not in force. -/
def filingFeeCentsFromApril2026 : Nat := 9019819

end CanadaMergers.CompetitionAct
