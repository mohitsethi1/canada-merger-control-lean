# Choices

Where the words leave a point open, or the code simplifies, this is what it does.

## Competition Act

1. **Mixed asset and share deals (s. 110(3.1)).** The figures are added together only where the share part meets the voting test in s. 110(3). This is one reading. A mixed deal has one operating-business flag, so run each part separately if they differ. The exemptions in s. 111(c) and (d) and in s. 113, other than asset securitization, are applied to the whole deal. The others, and s. 115 relief, only add a note.
2. **Starting above 50% (ss. 110(3)(b)(iii), 110(6)(b)).** Read literally, a holder above 50% who buys more is caught again. The code does that and, for shares, adds a warning. Usually the parties are already affiliates and s. 113(a) exempts the deal, but you have to set that flag.
3. **Affiliates' holdings and the 50% limit (s. 110(3)(b)(iii), s. 110(6)(b)).** The starting point counts what the acquirer and its affiliates hold. Subparagraph (iii) speaks only of the persons acquiring, so whether affiliates count is open. For shares, the result carries a note where this could matter. For an interest in a combination it does not.
4. **The Crown (s. 108(2)).** Two entities are not affiliated only because the Crown controls both. The code still treats the Crown and an entity it controls as affiliated. It does not link the Crown to anyone else: if the Crown and a company both control a partnership, the Crown and the company are not treated as affiliated. The definition of "entity" doesn't name the Crown, so the opposite reading is possible.
5. **Asset securitization (NTR s. 15).** Applied to asset deals only, not to purchases of shares or of an interest in a combination.
6. **Revenues (NTR s. 11).** The regulation says sales "in or from Canada generated from the assets in Canada". The Act says "in, from or into Canada". Enter the figure you have worked out.
7. **Financial statements (NTR ss. 6, 7, 12, 13).** The code tests whether a date is inside the window, in functions you run yourself. Whether the statements are the most recent ones is for you.
8. **Anti-avoidance (s. 113.1).** Mentioned on every Part IX result and never assessed.
9. **The s. 110 amount in a year with no new figure.** `Config.carriedForward` uses the year before (s. 110(8)(b)(ii)), but only if that year is built in. It gives $93 million for 2022 and 2027 and nothing for 2023 to 2025. The Bureau announced $93 million for 2022 to 2024. For 2025, that is only an inference from its 2026 release.
10. **Concentration index (s. 92(4)).** Measured in percentage points, on the 0 to 10,000 scale. The Act does not state the unit. Shares after the merger are added together unless you enter a forecast. Regulations could prescribe other values (s. 92(5)).
11. **Interim orders (s. 100(5)).** Day 30 is the 30th day after the order takes effect. If the day it takes effect counts as day 1, the order ends a day earlier.

## Investment Canada Act

12. **Control.** `ICA.check` takes the way control is acquired as an input. Run `ICA.mannerOf` (s. 28(1)) and `ICA.acquiresControl` (s. 28(3)) first.
13. **WTO and trade agreement investors (ss. 14.1(7), 14.11(7)).** Entered as yes or no. The changes those subsections make to the control rules are described in the code, not fully modelled. No treaty countries are listed.
14. **National security events in a net benefit review (s. 21(2) to (8)).** The new end date is worked out as written, even if it falls before the ordinary 45 or 30 days end. A longer period already agreed under s. 22(1) is not cut short.
15. **National security regulations.** Section 3 refers to "paragraph 25.2(4)(a)", but s. 25.2(4) has no paragraphs. Section 5 refers to an order "made by the Governor in Council", but the Minister now makes it. The periods are applied to the current provisions.
16. **A corporation deemed Canadian (s. 26(3)), and a determination for Part IV.1 (s. 26(2.11)).** It is deemed a Canadian for "any investment described in subsection 14(1)". The code treats that as any acquisition of control in the ways listed there, whatever its value, so no notice is needed. On a narrower reading, an acquisition below the limit is not "described in" s. 14(1), and a notice under s. 11(b) would still be due. A determination under s. 26(2.11) that an entity is not Canadian-controlled is applied only to Part IV.1, because that subsection begins "For the purposes of Part IV.1". The definition of "Canadian" in s. 3 names s. 26(2.11) without that limit, so the opposite reading is possible.
17. **Late notices (ss. 21(9), 22(4), 23(1)).** A notice under s. 23(1) that is sent after the last day does not stop deemed approval. Section 21(9) is "subject to" s. 23, which does not say in terms what happens to a late one.
18. **Asset value (Investment Canada Regulations s. 3.1(1)(a)).** The words cover a business "controlled by an investor", which means a non-Canadian. The code uses asset value for a business bought from a Canadian too, because s. 14(3) of the Act needs a figure.
19. **Cultural activities.** Schedule IV of the Regulations (for s. 15) says film or video "products", and s. 14.1(6) says film or video "recordings". The code treats the two lists as the same, so flagging a Schedule IV activity also brings in the $5 million and $50 million limits.

## Dates and numbers

20. **Holidays.** Part IX counts time under ss. 26 to 30 of the Interpretation Act and treats Saturday as a holiday (s. 108(3)). Sundays are built in. You list the others, including any provincial ones that apply.
21. **Time limits elsewhere.** Other deadlines are plain calendar counts. `Date.lastDayS26` moves one that ends on a Sunday or a listed holiday to the next day that isn't one (Interpretation Act s. 26). `NetBenefit.decision`, `NetBenefit.decisionDeadline` and `NationalSecurity.orderDeadline` (the last two only to test whether a notice or order was in time) and `Mergers.orderAvailable` (only for s. 97) already use it. So deemed approval is not reported while the Minister can still send a notice. Section 21(9) could be read as running from the plain 45th day.
22. **Leap years.** A year from February 29 ends on February 28 (Interpretation Act ss. 28(c), 37(1)).
23. **Input checks.** A share with a zero denominator, or above 100%, fails every limit test. Vote counts, market shares and dates are not checked, so enter real ones. Amounts are whole dollars, and subtraction stops at zero.

## Not modelled

`CanadaMergers.Index.leftOut` lists every section in `source/` that has no rule here. The ones most likely to matter are below, along with parts of sections that are otherwise covered.

- **Competition Act:** Crown agents (s. 2.1); the kinds of order the Tribunal can make (s. 92(1)); the tests for an interim order (ss. 100(1) to (3), 104(1)); conditional orders and provincial intervention (ss. 99, 101); information that can't be supplied, and certification (ss. 116 to 118); orders for failing to notify, other than the penalty cap (s. 123.1); what a notification must contain (NTR s. 16).
- **Investment Canada Act:** requests for information, interim conditions, undertakings, judicial review and reporting in a national security review (ss. 25.12, 25.3(1.1), 25.31, 25.5 to 25.9); indirect control (s. 28(2)(a), (c), (d)); control reached through several steps (s. 29(2)), rights to buy treated as exercised (s. 30(1)), part of a business (s. 31(2)) and when a new business is established (s. 32(1)); confidentiality, opinions, demands and penalties (ss. 36 to 43); what a notice or application must contain.
- **Amendments that are not in force**, such as pre-closing filing for prescribed sectors (S.C. 2024, c. 4).
