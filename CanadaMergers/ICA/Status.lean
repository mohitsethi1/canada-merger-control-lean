import CanadaMergers.Common.Judgment

/-!
# Investment Canada Act — investor status (s. 3, ss. 26–27)

Who is a "Canadian" (s. 3) and when an entity is "Canadian-controlled"
(s. 26). The same machinery, with the substitutions in ss. 14.1(7) and
14.11(7), decides whether an entity is "WTO investor-controlled" or
"trade agreement investor-controlled".

Computed: the voting-majority rules in s. 26(1)(a), (b), the presumption in
s. 26(1)(d), the trust rule in s. 26(2) and equal ownership in s. 26(6).

Judgment, taken as input: "controlled in fact" (s. 26(1)(c), (d), (2)), and
any ministerial determination or declaration (s. 26(2.1)–(2.32), (3)).

Section 27 (look-through of partnerships, trusts and joint ventures, bearer
shares, the 1% holders statement) changes who counts as owning votes. Apply it
when you build the holder list: where a partnership, trust or joint venture
owns the votes, list its partners, beneficiaries or members instead, in
proportion to their ownership interests in its assets (s. 27(a)). The exception
is a trust described in s. 26(2) (one not controlled in fact through its voting
interests): list it as one holder, with its own status. Mark bearer shares as
held outside the class unless shown otherwise (s. 27(c)).
-/

namespace CanadaMergers.ICA

open CanadaMergers

/-- The kind of entity, as far as s. 26 distinguishes them. -/
inductive EntityKind where
  | corporation
  | limitedPartnership
  | trust
  | other
  deriving Repr, DecidableEq, BEq

/-- One holder of voting interests in the entity being tested.

`inClass` is whether the holder is a Canadian (for s. 26 itself), a WTO
investor (s. 14.1(7)) or a trade agreement investor (s. 14.11(7)). In the last
two tests a Canadian holder is neither in the class nor an outsider: the
outsiders are "non-Canadians, other than" those investors (ss. 14.1(7)(a)(ii),
14.11(7)(a)(ii)). This model has no third value, so check a case with Canadian
holders by hand.

`group` is the id of the voting group (s. 3, "voting group") the holder
belongs to, if any. -/
structure Holder where
  votes : Nat
  inClass : Bool
  group : Option Nat := none
  deriving Repr

/-- Facts about the entity being tested. -/
structure EntityFacts where
  kind : EntityKind
  holders : List Holder
  /-- total voting interests outstanding -/
  totalVotes : Nat
  /-- s. 26(1)(c): it can be established that the entity is not controlled
  in fact through the ownership of its voting interests by one holder
  outside the class, or by a voting group in which members outside the class
  own one-half or more of the group's voting interests -/
  notControlledInFactByOutsiders : Finding := .undetermined
  /-- s. 26(1)(d)(i): controlled in fact through the ownership of its voting
  interests by one member of the class, or by a voting group in which members
  of the class own a majority of the group's voting interests -/
  controlledInFactByClass : Finding := .undetermined
  /-- s. 26(1)(d)(ii) and s. 26(2): not controlled in fact through the
  ownership of its voting interests -/
  notControlledInFact : Finding := .undetermined
  /-- s. 26(1)(d)(ii): at least two-thirds of the directors (corporation) or
  general partners (limited partnership) are in the class; s. 26(2): at least
  two-thirds of the trustees are in the class -/
  twoThirdsInClass : Bool := false
  deriving Repr

def votesWhere (hs : List Holder) (p : Holder → Bool) : Nat :=
  (hs.filter p).foldl (fun acc h => acc + h.votes) 0

def isMajorityOf (part total : Nat) : Bool := part * 2 > total

def groupIds (hs : List Holder) : List Nat :=
  hs.foldl (fun acc h => match h.group with
    | some g => if acc.contains g then acc else acc ++ [g]
    | none => acc) []

/-- One holder with the given membership owns a majority, or the members of
one voting group who have that membership together own a majority
(s. 26(1)(a) for the class; s. 26(1)(b) for those outside it). -/
def oneOrGroupMajority (e : EntityFacts) (member : Bool) : Bool :=
  let single := e.holders.any (fun h => h.inClass == member && isMajorityOf h.votes e.totalVotes)
  let byGroup := (groupIds e.holders).any (fun g =>
    isMajorityOf (votesWhere e.holders (fun h => h.inClass == member && h.group == some g)) e.totalVotes)
  single || byGroup

/-- s. 26(1) and (2), with "Canadian" read as the class.

`.met` means the entity is controlled by the class (for s. 26 itself:
Canadian-controlled). Where s. 26(1)(c) applies and the fact needed is not
established, the result is the finding you supplied; s. 26(1) does not say in
terms what follows if (c) fails, so `.notMet` there is your call. -/
def classControlled (e : EntityFacts) : Finding :=
  if e.kind == .trust && e.notControlledInFact == .met then
    -- s. 26(2): subsection (1) does not apply
    if e.twoThirdsInClass then .met else .notMet
  else if oneOrGroupMajority e true then .met              -- s. 26(1)(a)
  else if oneOrGroupMajority e false then .notMet          -- s. 26(1)(b)
  else if isMajorityOf (votesWhere e.holders (·.inClass)) e.totalVotes then
    e.notControlledInFactByOutsiders                       -- s. 26(1)(c)
  else
    -- s. 26(1)(d): presumed not controlled by the class unless the contrary is
    -- established under (i) or (ii)
    if e.controlledInFactByClass == .met then .met
    else if (e.kind == .corporation || e.kind == .limitedPartnership) &&
            e.notControlledInFact == .met && e.twoThirdsInClass then .met
    else .notMet

/-- s. 26(6): two persons own equally all the voting shares of a corporation
and at least one of them is a non-Canadian. -/
def equalOwnershipWithNonCanadian (e : EntityFacts) : Bool :=
  match e.holders with
  | [h1, h2] => e.kind == .corporation && h1.votes == h2.votes &&
      h1.votes + h2.votes == e.totalVotes && (!h1.inClass || !h2.inClass)
  | _ => false

/-- Ministerial determinations and declarations that an entity is not
Canadian-controlled. -/
structure MinisterialStatus where
  /-- s. 26(2.1) (prescribed cultural activity) or s. 26(2.2) declaration -/
  s26_2_1 : Bool := false
  /-- s. 26(2.11): for Part IV.1 only -/
  s26_2_11 : Bool := false
  /-- s. 26(2.31) or (2.32): controlled in fact by state-owned enterprises -/
  s26_2_31 : Bool := false
  deriving Repr

/-- Whether an entity is Canadian-controlled under s. 26, holders marked
`inClass` when they are Canadians. `forPartIV1` applies s. 26(2.11). -/
def canadianControlled (e : EntityFacts) (m : MinisterialStatus := {}) (forPartIV1 : Bool := false) : Finding :=
  if m.s26_2_1 || m.s26_2_31 || (forPartIV1 && m.s26_2_11) then .notMet
  else if equalOwnershipWithNonCanadian e then .notMet
  else classControlled e

/-- s. 14.1(7)(b) / s. 14.11(7)(b): where a Canadian and a WTO investor (or
trade agreement investor) own equally all the voting shares of a corporation,
the corporation is deemed WTO investor-controlled (trade agreement
investor-controlled). Pass `bothCanadianAndInvestor` when that is the case.

This is paragraph (c) of the definitions in ss. 14.1(6) and 14.11(6) only.
Paragraphs (d) and (e) can make a corporation, limited partnership or trust that
no one controls in fact through its voting interests an investor of that kind,
if at least two-thirds of its directors, general partners or trustees are "any
combination of Canadians and" those investors. Check those by hand. -/
def investorControlled (e : EntityFacts) (bothCanadianAndInvestor : Bool := false) : Finding :=
  if bothCanadianAndInvestor then .met else classControlled e

/-- s. 3, "Canadian". -/
inductive Person where
  /-- s. 3 "Canadian" (a) -/
  | citizen
  /-- s. 3 "Canadian" (b): a permanent resident ordinarily resident in Canada
  for not more than one year after first becoming eligible to apply for
  citizenship -/
  | permanentResidentWithinOneYear
  /-- s. 3 "Canadian" (c): a Canadian government (federal, provincial or
  local) or an agency of one -/
  | canadianGovernment
  /-- s. 3 "Canadian" (d): an entity, with the s. 26 result and any
  determination under s. 26(2.1) or (2.31) or declaration under s. 26(2.2) or
  (2.32). Do not enter a determination under s. 26(2.11) here: set
  `InvestorProfile.notCanadianS26_2_11` (CHOICES.md, item 16). -/
  | entity (controlled : Finding) (determinationOrDeclaration : Bool)
  /-- any other individual, government or agency -/
  | other
  deriving Repr

/-- s. 3 "Canadian". A "non-Canadian" is anyone who is not (s. 3). -/
def isCanadian : Person → Finding
  | .citizen => .met
  | .permanentResidentWithinOneYear => .met
  | .canadianGovernment => .met
  | .entity c d => if d then .notMet else c
  | .other => .notMet

/-- The investor's status for the review thresholds. These are facts you
supply; each is defined in the Act. -/
structure InvestorProfile where
  /-- s. 3 "Canadian" (use `isCanadian`); a Canadian is outside Parts III, IV
  and IV.1, which deal with investments by non-Canadians. Do not set this for
  a corporation that is only deemed Canadian under s. 26(3); use
  `deemedCanadianS26_3` instead. -/
  canadian : Bool := false
  /-- s. 26(2.11): the Minister has determined that this Canadian-controlled entity
  is not one for the purposes of Part IV.1. Leave `canadian` set: Parts III and IV
  still do not apply. -/
  notCanadianS26_2_11 : Bool := false
  /-- s. 26(3): a publicly traded Canadian corporation that the Minister has
  notified is deemed a Canadian "for the purpose of making any investment
  described in subsection 14(1)", except one in a prescribed cultural
  activity. `check` takes that to be any acquisition of control, whatever its
  value (CHOICES.md, item 16). The deeming lasts only while the material facts
  stay substantially unchanged, and for no more than two years from the
  notification (s. 26(5)), so do not set this after that. It does not apply
  for Part IV.1 (s. 26(3.1)) or to the establishment of a new business. -/
  deemedCanadianS26_3 : Bool := false
  /-- s. 14.1(6) "WTO investor". Set it whenever the definition is met, including
  for a trade agreement investor or a state-owned enterprise: a government of a
  WTO Member is a WTO investor (paragraph (b)). ss. 14.1(1.1) and (4) turn on
  this flag. -/
  wto : Bool := false
  /-- s. 14.11(6) "trade agreement investor". Many are also WTO investors; if so,
  set both. -/
  tradeAgreement : Bool := false
  /-- s. 3 "state-owned enterprise": a foreign government or its agency; an
  entity controlled or influenced, directly or indirectly, by one; or an
  individual acting under the direction or influence of one. Whether an
  entity is "influenced" is a judgment you make before setting this. -/
  soe : Bool := false
  deriving Repr

end CanadaMergers.ICA
