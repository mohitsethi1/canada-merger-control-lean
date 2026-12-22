# Canadian merger control and foreign investment review, in Lean

This is a personal project, shared for discussion. It is not legal advice, it has not been independently reviewed, and it should not be relied on for a real transaction. The views and any errors are the author's own and not those of any employer, and using it does not create a lawyer-client relationship. It restates, as code that a computer checks, the main rules in:

- the merger provisions of the **Competition Act**: the s. 2 definitions it relies on (affiliation and control), Part VIII (ss. 91–103, and s. 104(1.1)), Part IX notification (ss. 108–124), and the **Notifiable Transactions Regulations** (NTR, SOR/87-348);
- the **Investment Canada Act**, with the **Investment Canada Regulations** (SOR/85-611) and the **National Security Review of Investments Regulations** (NSR Regulations, SOR/2009-271).

Some provisions are not modelled. They include:

- Competition Act: ss. 99, 101, 116 to 118 and 124, the kinds of order available under s. 92(1), and the orders under s. 123.1 other than the penalty cap;
- ICA: ss. 25.12, 25.3(1.1) (interim conditions), 25.31, 25.5 to 25.9, 27, 28(2)(a), (c) and (d), 29 to 31 and 36 to 43 (only the daily penalty amount in s. 40(2)(d) is recorded).

This list is not complete. What the code does decide is set out below.

The statute texts used are in `source/`, except the Interpretation Act sections mentioned in this file (ss. 3, 14, 26 to 30, 35 and 37). They are unofficial copies of the Justice Laws consolidations. The ICA copy is current to 2026-12-07 (last amended 2026-12-01) and the others to 2026-11-29. On 2026-12-22 the sections and schedules in them (149 sections and 6 schedules) were compared by script with the official XML that the Department of Justice publishes at github.com/justicecanada/laws-lois-xml, using `tools/verify_official.py`, with no differences in words or punctuation. The XML files carry their own date stamps: the ICA 2026-12-07, the Competition Act 2026-03-31 and the three regulations 2025-07-24. Each has the same last-amended date as the copy here. The script runs on GitHub whenever `source/` changes (the official-text workflow). It leaves out marginal notes (which are not part of the law, Interpretation Act s. 14), section headings, amendment citations, repealed ranges, footnotes, the enacting text before the first section, round brackets, formatting, and the notes and "[sic]" marks added to the copies, and it treats different kinds of quotation marks and dashes as the same. The official consolidations are on laws-lois.justice.gc.ca. Federal law is Crown copyright, reproduced here under the Reproduction of Federal Law Order (SI/97-5); these copies are not an official version. Each rule in the code cites the section it comes from. Where the code makes a choice that the words don't settle, it says so in a comment, in the list below, or both.

Amendments that have been passed but are not in force are not modelled. One example is the ICA amendments in S.C. 2024, c. 4 that are not yet in force, such as pre-implementation filing for prescribed sectors. The official ICA XML read on 2026-12-22 (date-stamped 2026-12-07) lists these ICA amendments as not in force: S.C. 2024, c. 4, ss. 2, 3, 4(2), 7(1) and (2), 8, 12, 14(1), 20(1) and (2), and 21(1) to (3). The ICA schedule includes the Canada–Indonesia agreement, added on December 1, 2026 by S.C. 2026, c. 8, s. 17. The code does not list treaty countries: whether an investor is a trade agreement investor is an input you enter. The Competition Act XML (date-stamped 2026-03-31) lists no amendments that are not in force. Check the current Justice Laws "amendments not in force" list for later changes.

## How to check a deal

1. Copy `Checks/MyDeal.lean` to `Checks/LocalDeal.lean`. Git ignores files named `Checks/Local*.lean`, so your figures stay on your computer.
2. Change everything marked `CHANGE` (party sizes, target size, shareholding, exemptions, any earlier filing under s. 115, investor type, how control is acquired, cultural business, who controls the target now, ICA exemptions, values and the year). The template uses the 2026 amounts. The ICA amounts are those for the year in which the investment is implemented (ss. 14.1(1)(e), 14.11(1)(b)), so a deal that closes in 2027 needs the 2027 amounts. The code has ICA amounts for 2025 and 2026 only. For another year, pass your own to `ICA.check`.
3. Install Lean 4 (see Building below) and VS Code with its "Lean 4" extension, and open this folder. Run `lake build` once in a terminal: until the library is built, Lean shows an error instead of an answer. Then open your copy and click on an `#eval` line. The answer appears in the Lean InfoView panel. If your copy was already open, run the "Restart File" command (Ctrl+Shift+X, or Cmd+Shift+X on a Mac).

Do not commit real deal facts. Anything pushed to a public repository or fork, including its build log, is public.

The answer lists the provisions relied on. For Part IX, it says whether the party-size test (s. 109) and the transaction-size test (s. 110) are met, any exemption found (ss. 111–113), any s. 115 relief, and whether notification is required. For the ICA, it says whether the investment is outside the Act, exempt, notifiable or reviewable, which threshold applied, whether it can close before approval (s. 16), whether s. 15 could bring it into review, and whether Part IV.1 can still apply.

## What the code decides, and what it leaves to you

**Decided mechanically (rule-like provisions):**

- Competition Act:
  - affiliation and control (s. 2(2)–(4)), including the Crown carve-out in s. 108(2);
  - party size, $400M (s. 109);
  - transaction size, $93M for 2026, with the voting limits (20% public, 35% private, 50% once above those), aggregation, amalgamations and combinations (s. 110);
  - which exemptions reach which transactions (ss. 111–113, NTR s. 15), and s. 115 relief;
  - NTR asset and revenue figures, the reference date, and the statement windows;
  - deemed receipt after 5 p.m. (s. 108(4)), holidays (s. 108(3)), the 30-day waiting period and the timing after a supplementary information request (ss. 114, 123), lapse of a notice (s. 119), and the cap on administrative monetary penalties (s. 123.1);
  - the structural presumption: the concentration index rises by more than 100, and the index is more than 1,800 or the parties' share is more than 30% (s. 92(2)–(4); regulations may prescribe different values under s. 92(5), so check for any);
  - the effect of the presumption (s. 92(2)), the s. 94 exceptions, s. 95 joint ventures, limitation periods (s. 97), protection after an advance ruling certificate (s. 103), and interim order durations (s. 100).
- Investment Canada Act:
  - who is a Canadian and Canadian-controlled (s. 3, s. 26), including the voting-group, trust and 50/50 rules;
  - acquisition of control: the manners in s. 28(1) (`ICA.mannerOf`) and the presumptions in s. 28(3) (`ICA.acquiresControl`), both in `ICA/Control.lean`. The review check (`ICA.check`, in `ICA/Review.lean`) takes the manner as an input and does not run the s. 28(3) test itself, so run `ICA.acquiresControl` first for a share deal;
  - exemptions (s. 10);
  - notification versus review, and which threshold applies (ss. 11, 14, 14.1, 14.11), including state-owned enterprise (SOE), WTO, trade agreement, indirect and cultural business rules;
  - asset value and enterprise value (Regulations ss. 3.1, 3.3–3.5);
  - the pre-closing bar and its exceptions (s. 16);
  - the net benefit timeline, including national security extensions and deemed approval (ss. 18, 21–23);
  - the national security review periods (Part IV.1 and SOR/2009-271, ss. 2 to 6).

**Left to you, as explicit inputs (open-textured tests).** Most of these come in as a finding of *met*, *not met* or *undetermined*. State-owned enterprise status and the exemption facts are yes/no flags, and net benefit and national security come in as the dates and results of the notices and orders. The code then applies the consequences. The statutory factors are listed in the code for reference.

- whether there is a "merger", including whether an interest is "significant" (s. 91);
- substantial lessening or prevention of competition (s. 92(1)), with the s. 93 factors (a)–(h), including (g.1)–(g.5); whether the presumption is rebutted (s. 92(2));
- s. 95(1)(a) and (e) for joint ventures;
- "controlled in fact" (ICA s. 26(1)(c), (d), s. 26(2), s. 28(2)(b)(ii), s. 28(3)(c));
- "all or substantially all" of the assets (ICA s. 28(1)(c));
- whether an entity is a state-owned enterprise, where that turns on "influence" (ICA s. 3);
- net benefit (ICA s. 21), with the s. 20 factors (a)–(f);
- national security (ICA ss. 25.2, 25.3). The Act lists no factors, and published guidelines are policy, not law, so they are not modelled;
- the facts behind each exemption flag (for example "ordinary course of business").

## Figures included

| Figure | Value | Source | Status |
|---|---|---|---|
| Part IX party size (s. 109) | $400M | Act | in the Act |
| Part IX transaction size (s. 110), 2026 | $93M | Competition Bureau release, March 2, 2026 | confirmed for 2026; no 2026 Gazette notice found |
| Part IX transaction size, 2021 | $93M | Canada Gazette, Feb 13, 2021 | confirmed |
| Part IX transaction size, 2022–2024 | $93M | Competition Bureau releases, Feb 8, 2022, Feb 3, 2023 and Feb 28, 2024 | announced as unchanged; not built into the code, so `Config.forYear` returns no amount and you pass it yourself (for 2022, see item 11 below) |
| Part IX transaction size, 2025 | $93M (inferred) | Competition Bureau release, March 2, 2026 | no 2025 release or Gazette notice found; not built into the code, so pass it yourself |
| Merger filing fee from April 1, 2026 | $90,198.19 | Bureau release, March 27, 2026 | confirmed (for reference only); a two-tier fee ($50,000 or $160,000) is proposed from April 1, 2027 |
| ICA direct / indirect limits (s. 14(3), (4)) | $5M / $50M asset value | Act | in the Act |
| ICA trade agreement investors, 2026 | $2.179B enterprise value | Canada Gazette I, Jan 24, 2026 | confirmed |
| ICA WTO investors, 2026 | $1.452B enterprise value | same | confirmed |
| ICA WTO SOE investors, 2026 | $578M asset value | same | confirmed |
| ICA, 2025 | $2.079B / $1.386B / $551M | Canada Gazette I, Jan 11, 2025 | confirmed |
| ICA, other years | (not set) | — | not included; pass your own |

The quoted sentences and links are in `source/annual-figures.md`.

## Choices and assumptions to be aware of

1. **Interpretation Act.** Part IX counts time "in accordance with sections 26 to 30 of the Interpretation Act" (s. 108(3)). The rules used were checked against that Act on 2026-12-11: Sunday is a holiday (s. 35(1)); you list the other holidays yourself, federal ones from s. 35(1) and any provincial ones that apply (Boxing Day is not a federal holiday); a period that ends on a holiday runs to the next day that isn't one (s. 26); "within" a period excludes the day it is counted from (s. 27(5)); "at least" a number of days means clear days (s. 27(1)). The waiting-period results show both the raw and the adjusted date. The hostile-bid target deadline (`hostileTargetDeadlineAdjusted`) and the s. 119 period (one year, or a longer one the Commissioner specifies) are adjusted the same way.
2. **s. 110(3.1) (mixed asset and share deals).** The aggregated figures are used only where the share part meets the s. 110(3) voting test. This is one reading.
3. **Starting above 50% (s. 110(3)(b)(iii)).** A holder of more than 50% of the votes normally controls the corporation already (s. 2(4)(a)), so the parties are usually affiliates of each other and a further purchase is exempt under s. 113(a). The code does not assume this: set `allPartiesAffiliates`. Without that flag the words of s. 110(3)(b) are applied literally: an acquirer above 50% who buys more is caught if it ends above 50%. The result carries a warning, because the words don't settle this.
4. **NTR s. 11** speaks of sales "in or from Canada generated from the assets in Canada", while the Act speaks of sales "in, from or into Canada" generated from all the assets, whether or not they are in Canada. Revenue figures are entered as you compute them.
5. **The concentration index** uses percentage points (the 0–10,000 scale), which is the scale on which the s. 92(3) values make sense. The Act doesn't state the unit. Post-merger shares default to simple addition; pass your own forecast if you have one.
6. **NSR Regulations s. 3** refers to "paragraph 25.2(4)(a)", but s. 25.2(4) no longer has paragraphs. **s. 5** refers to the order "made by the Governor in Council", but s. 25.3(1) now has the Minister make it. The periods are applied as written to the current provisions.
7. **Dates.** Adding a year to February 29 gives February 28 (Interpretation Act ss. 28(c), 37(1)). Amounts are whole dollars, and subtraction never goes below zero.
8. **s. 113.1 anti-avoidance** is flagged on every Part IX result and not assessed.
9. **Affiliates and the 50% top-up (s. 110(3)(b)(iii)).** The 50% limit applies if the acquirer already owns more than 20% (public) or 35% (private). The code measures that starting point on the shares that the acquirer and its affiliates hold, as entered. The words of (iii) speak of the person or persons acquiring, so whether affiliates count there is open. The result carries a note where this could change the answer. The code makes the same two choices for an interest in a combination (s. 110(6)(b)): affiliates' existing interests count, and an acquirer already above 50% is caught again unless an exemption is flagged (s. 113(a) will usually apply there too; see item 3). The result carries no note in that case.
10. **Mixed asset and share deals.** A mixed deal has one "operating business" flag for both legs, so run each leg separately if they differ. If you flag s. 111(c) or (d), or a s. 113 exemption other than asset securitization, it is applied to the whole deal. If you flag s. 111(a), (b), (e) or (f), asset securitization, or s. 115 relief, the result carries a note but the exemption or relief is not applied.
11. **Carry-forward of the s. 110 amount.** Under s. 110(8)(b)(ii), the amount for a year with no new published figure is the previous year's. `PartIX.Config.carriedForward` applies that, but only from the year before, and only if that year is confirmed in the code. It therefore gives $93M for 2022 (from 2021) and for 2027 (from 2026), and nothing for 2023 to 2025.
12. **Interim orders (s. 100(5)).** The 30 days are counted from the day the order takes effect, so day 30 is the 30th day after. A reader could count the day it takes effect as day 1, which gives one day less.
13. **NTR "most recent" statements.** `NTR.auditedStatementsUsable` and `NTR.booksDateUsable` test whether a statement or book date falls inside the NTR windows. `PartIX.check` does not run them, so run them yourself. They do not test whether the figures are the most recent ones available. That is for you.
14. **ICA s. 14.1(7) and s. 14.11(7).** Whether an investor is a WTO or trade agreement investor is entered as a yes/no input, and `ICA.check` does not test the facts behind it. The substitutions those subsections make in the control rules are described, not fully modelled.
15. **ICA and Part VIII dates.** The functions that return ICA deadlines (45 days, 30 days, the national security periods) and Competition Act Part VIII dates (the limitation periods in s. 97, the one-year period in s. 103 and the interim order dates in s. 100) give plain calendar counts. The Interpretation Act applies to every federal enactment unless a contrary intention appears (s. 3(1)), so s. 26 can move a time limit that ends on a holiday to the next day that isn't one. `Date.lastDayS26` does that. Sunday counts as a holiday and you list the others. Saturday doesn't count, because Competition Act s. 108(3) is for Part IX only. Three functions use it for you: `ICA.NetBenefit.decision`, `ICA.NetBenefit.decisionDeadline` (only to test whether a notice or order that extends the period was in time) and `CompetitionAct.Mergers.orderAvailable` (for the s. 97 limit only, not the one-year period in s. 103). So an investment isn't reported as deemed approved while the Minister can still send a notice. ICA s. 21(9) could be read as running from the plain 45th day instead, which would be earlier.
16. **Input checks.** A `Share` value with a zero denominator, or more than 100%, fails every threshold test rather than passing one. The vote counts in `ICA/Status.lean` and the market shares in `CompetitionAct/Mergers.lean` are not checked this way, so check those totals yourself. Dates are not checked for validity (a February 30 is accepted), so enter real dates.
17. **The Crown and its corporations (s. 108(2)).** For Part IX, two entities are not affiliated only because the Crown controls both. The words don't mention the link between the Crown and a corporation it controls, so the code keeps that link. The s. 2(1) definition of "entity" doesn't name the Crown, so the opposite reading is possible.
18. **Asset securitization (NTR s. 15).** The exemption speaks of acquiring "financial assets" and "assets other than financial assets". The code applies it to asset deals only, not to a purchase of voting shares or of an interest in a combination.
19. **National security events in a net benefit review (ICA s. 21(2)–(8)).** The new end date is worked out as written, even if it falls before the ordinary 45 or 30 days end. That can happen where the national security notice was sent well before the certified date. A longer period already agreed under s. 22(1) is not cut short. If the period ends on a Sunday or other holiday, a national security notice or order on the next day that isn't one is treated as in time (Interpretation Act s. 26). The words "before the end of the 45-day period" could be read more strictly.

## Layout

- `CanadaMergers/Common/`: money, shares, dates, judgment inputs.
- `CanadaMergers/CompetitionAct/`: `Affiliation`, `NTR`, `Thresholds`, `PartIX`, `WaitingPeriod`, `Mergers`.
- `CanadaMergers/ICA/`: `Thresholds`, `Status`, `Control`, `Valuation`, `Review`, `NetBenefit`, `NationalSecurity`.
- `Tests/`: worked examples, both notifiable and not. Every example is checked on each build, so a wrong answer fails the build.
- `Checks/MyDeal.lean`: a template with made-up figures.
- `source/`: unofficial copies of the statutes and regulations, and the annual figures with links.

## Building

You need Lean 4 (installed through `elan`). The version is pinned in `lean-toolchain`. Run `lake build`. The GitHub Actions workflow in `.github/workflows/build.yml` does the same on every push.
