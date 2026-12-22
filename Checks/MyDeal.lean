import CanadaMergers

/-!
# Template: check one deal

Illustration only. Not legal advice. The figures below are made up.

Copy this file to `Checks/LocalDeal.lean` (git-ignored), change everything
marked CHANGE, and build (`lake build Checks`) or open it in VS Code with the
Lean extension. Do not commit real deal facts. The `#eval` lines
print the answer with the provisions relied on.

Every figure is in Canadian dollars. Shares are `Share.pct n` for n%, or
`⟨votes, totalVotes⟩`.
-/

open CanadaMergers

namespace Checks.MyDeal

/-! ## 1. Competition Act, Part IX: is a pre-merger notification needed? -/

open CanadaMergers.CompetitionAct.PartIX in
def competitionDeal : Deal :=
  { -- s. 109: the parties with their affiliates, assets in Canada and gross
    -- revenues from sales in, from or into Canada.          CHANGE
    parties := { assetsInCanada := 500 * million, revenues := 300 * million },
    -- s. 110: the target. Here: voting shares of a private corporation that
    -- carries on an operating business, buying from 0% to 40%.   CHANGE
    tx := .shares { assetsInCanada := 120 * million, revenuesFromAssets := 60 * million }
      (operatingBusiness := true) (publiclyTraded := false) (Share.pct 0) (Share.pct 40),
    -- ss. 111–113: set any exemption that applies.          CHANGE
    exemptions := {},
    -- s. 115: an earlier filing that may cover this acquisition.   CHANGE
    prior := {} }

-- s. 110(8): the amount is set for each year. This is the 2026 amount.  CHANGE
open CanadaMergers.CompetitionAct.PartIX in
#eval check { transactionThreshold := 93 * million } competitionDeal

/-! ## 2. Investment Canada Act: notification or review? -/

open CanadaMergers.ICA in
def icaCase : Case :=
  { -- s. 14.1(6), s. 14.11(6), s. 3: who the investor is.    CHANGE
    investor := { wto := true, tradeAgreement := true, soe := false },
    -- s. 28(1): how control is acquired (.a .b .c .dI .dII).  CHANGE
    investment := .acquireControl .a,
    -- s. 14.1(6): cultural business; s. 15(a): Schedule IV activity;
    -- ss. 14.1(6), 14.11(6): who controls the business now.   CHANGE
    target := { culturalBusiness := false, prescribedCulturalActivity := false,
                controlledByWTOInvestor := false, controlledByTradeAgreementInvestor := false },
    -- s. 10: set any exemption that applies.                 CHANGE
    s10 := {}, s10_1_1 := false, s10_2 := false,
    -- Regulations s. 3.1 asset value; ss. 3.3–3.5 enterprise value.  CHANGE
    values := { assetValue := 400 * million, enterpriseValue := some (2500 * million) } }

-- ss. 14.1(1)(e), 14.11(1)(b): the year the investment is implemented.  CHANGE
open CanadaMergers.ICA in
#eval checkForYear icaCase 2026

end Checks.MyDeal
