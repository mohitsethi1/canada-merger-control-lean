# Canadian merger control and foreign investment review, in Lean

The merger notification rules in the Competition Act and the review rules in the Investment Canada Act, written as [Lean 4](https://lean-lang.org) code. You enter the facts of a deal. The code works out whether it has to be notified or reviewed, and names the sections it relied on.

A personal project. It is not legal advice, no one has independently reviewed it, and it should not be relied on for a real transaction. Take it and use it however you like.

## What it covers

| Law | Provisions | Code |
|---|---|---|
| Competition Act | s. 2 (affiliation and control) | `CompetitionAct/Affiliation` |
| | Part IX: size tests, exemptions, s. 115 relief, lapse, penalty cap | `CompetitionAct/PartIX`, `Thresholds` |
| | Part IX: waiting periods, holidays, supplementary information requests | `CompetitionAct/WaitingPeriod` |
| | Part VIII: structural presumption, exceptions, time limits, interim orders | `CompetitionAct/Mergers` |
| Notifiable Transactions Regulations | asset and revenue figures, reference date, statement windows | `CompetitionAct/NTR` |
| Investment Canada Act | who is a Canadian, acquisition of control | `ICA/Status`, `ICA/Control` |
| | exemptions, notification or review, which limit applies, closing before approval | `ICA/Review`, `ICA/Thresholds` |
| | net benefit timeline, national security timeline | `ICA/NetBenefit`, `ICA/NationalSecurity` |
| Investment Canada Regulations | asset value and enterprise value | `ICA/Valuation` |
| National Security Review of Investments Regulations | review periods | `ICA/NationalSecurity` |

The annual amounts built in are the s. 110 amount for 2021 and 2026 and the Investment Canada Act amounts for 2025 and 2026. Pass your own for any other year. Sources are in [`source/annual-figures.md`](source/annual-figures.md).

## What it leaves to you

Some tests are judgments, so the code takes the answer from you as *met*, *not met* or *undetermined* and applies the consequences. Examples are whether a merger lessens competition substantially, whether someone has control in fact, and whether the assets are "all or substantially all" of a business. It does not predict what the Commissioner, the Tribunal or the Minister will decide.

Where the words of the Act don't settle a point, [`CHOICES.md`](CHOICES.md) and the notes in the index say which reading the code takes. `CHOICES.md` also lists what is not modelled.

## Use it

Install Lean with [`elan`](https://github.com/leanprover/elan), then run `lake build`. [`Example.lean`](Example.lean) checks one made-up deal under both Acts. Copy it to `Local.lean`, change the facts, and run `lake env lean Local.lean`. Git ignores `Local*.lean`, so your facts stay on your computer.

To use it in another Lean project, add this to `lakefile.toml`:

```toml
[[require]]
name = "CanadaMergers"
git = "https://github.com/mohitsethi1/canada-merger-control-lean"
rev = "main"
```

```lean
import CanadaMergers
open CanadaMergers CompetitionAct.PartIX

def deal : Deal :=
  { parties := { assetsInCanada := 500 * million, revenues := 300 * million },
    tx := .shares { assetsInCanada := 120 * million, revenuesFromAssets := 60 * million }
      (operatingBusiness := true) (publiclyTraded := false) (Share.pct 0) (Share.pct 40) }

#eval (check { transactionThreshold := 93 * million } deal).notifiable  -- true
```

There are no dependencies. Everything is under the `CanadaMergers` namespace.

## The index

[`CanadaMergers/Index/`](CanadaMergers/Index) has one record for each rule: an id, the provision, the kind of rule, its exact words, the definitions that apply it and the facts you supply. `CanadaMergers.Index.rules` is the whole list, and `CanadaMergers.Index.leftOut` lists the sections in `source/` that have no rule here. For use outside Lean, `python3 tools/check_index.py --json` prints the list as JSON.

## What is checked

On every push, GitHub Actions:

- compiles the code and 345 worked examples, so a wrong answer fails the build;
- confirms that every definition named in the index exists;
- confirms that every quotation in the index is word for word in `source/`, and that no section is missing without being listed (`tools/check_index.py`).

When `source/` changes, it also compares those texts with the official XML from the Department of Justice (`tools/verify_official.py`). The last comparison, on 2026-12-22, found no differences. The Investment Canada Act is current to 2026-12-07 and the rest to 2026-11-29. Amendments that are not in force are not modelled.

These checks show that the quotations are right and that the code gives the expected answers in those examples. They do not show that the code reads the law correctly.

## Licence

The code is under the [MIT licence](LICENSE). Federal law in `source/` and in the index is Crown copyright, reproduced under the Reproduction of Federal Law Order (SI/97-5). It is not an official version. The official one is at [laws-lois.justice.gc.ca](https://laws-lois.justice.gc.ca).
