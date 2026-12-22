import CanadaMergers.Common.Basic

/-!
# Competition Act — control, subsidiaries and affiliation (s. 2(2)–(4))

Source: Competition Act, R.S.C. 1985, c. C-34, s. 2, current to 2026-11-29
(source/competition-act-s2-and-part-VIII-mergers.md).

You describe a corporate group as a list of nodes, each naming the entity
or individual that controls it directly. The control tests of s. 2(4) are
provided as helpers so you can check each link; the affiliation rules of
s. 2(2) are then applied to the whole chain.
-/

namespace CanadaMergers.CompetitionAct

/-! ## Control tests, s. 2(4) -/

/-- s. 2(4)(a): a corporation is controlled by an entity or individual (other
than Her Majesty) if (i) securities carrying more than 50% of the votes that
may be cast to elect directors are held, directly or indirectly, otherwise
than by way of security only, by or for the benefit of that entity or
individual, and (ii) those votes are sufficient, if exercised, to elect a
majority of the directors.

`votesHeld` must exclude securities held by way of security only. -/
def corporationControlled (votesHeld : Share) (sufficientToElectMajority : Bool) : Bool :=
  votesHeld.gtPct 50 && sufficientToElectMajority

/-- s. 2(4)(b): a corporation is controlled by Her Majesty in right of Canada
or a province if (i) controlled in the manner in para. (a), or (ii) for a
corporation without share capital, a majority of the directors (other than
ex officio directors) are appointed by the Governor in Council / Lieutenant
Governor in Council or a Minister. -/
def corporationControlledByCrown
    (controlledAsInParaA : Bool) (withoutShareCapital : Bool)
    (directorsAppointedByCrown : Share) : Bool :=
  controlledAsInParaA || (withoutShareCapital && directorsAppointedByCrown.isMajority)

/-- s. 2(4)(c): an entity other than a corporation is controlled by an entity
or individual that, directly or indirectly, holds an interest entitling it to
more than 50% of the profits or more than 50% of the assets on dissolution. -/
def nonCorporationControlled (profitsShare assetsOnDissolutionShare : Share) : Bool :=
  profitsShare.gtPct 50 || assetsOnDissolutionShare.gtPct 50

/-! ## Groups and affiliation, s. 2(2)–(3) -/

/-- A member of a corporate group. `controller` is the id of the entity or
individual that controls this node directly under s. 2(4); control through
subsidiaries follows from the chain ("directly or indirectly, whether through
one or more subsidiaries or otherwise"). -/
structure Node where
  id : Nat
  name : String := ""
  controller : Option Nat := none
  /-- Her Majesty in right of Canada or a province (relevant to s. 108(2)). -/
  isCrown : Bool := false
  isIndividual : Bool := false
  deriving Repr

abbrev Group := List Node

def findNode (g : Group) (i : Nat) : Option Node := g.find? (fun n => n.id == i)

/-- The node itself followed by everyone who controls it, directly or
indirectly (s. 2(3), 2(4)). `fuel` bounds the chain length. -/
def controlChain (g : Group) : Nat → Nat → List Nat
  | 0, i => [i]
  | fuel + 1, i =>
    match (findNode g i).bind (fun n => n.controller) with
    | some p => i :: controlChain g fuel p
    | none => [i]

def defaultFuel : Nat := 64

def isCrownId (g : Group) (i : Nat) : Bool :=
  match findNode g i with
  | some n => n.isCrown
  | none => false

/-- s. 2(3): `a` is a subsidiary of the entity `b` if it is controlled
(directly or indirectly) by `b`. An individual is not an entity (s. 2(1)), so
the answer is false if `b` is marked `isIndividual`. -/
def isSubsidiaryOf (g : Group) (a b : Nat) : Bool :=
  a != b && !((findNode g b).any (·.isIndividual)) && (controlChain g defaultFuel a).contains b

/-- s. 2(2)(a)–(c): two members are affiliated if one is the subsidiary of
the other, both are subsidiaries of the same entity, each is controlled by
the same entity or individual, or (para. (b)) both are affiliated with the
same entity at the same time; an individual is affiliated with an entity it
controls (para. (c)). For a group described by direct-control links, all of
these come to: the two share a common controller, or one controls the other.

This assumes each member has at most one controller. An entity other than a
corporation can have two under s. 2(4)(c): one entitled to more than 50% of its
profits, another to more than 50% of its assets on dissolution. If both are
entities, s. 2(2)(b) deems them affiliated with each other. The model does not
capture that, so check that case by hand.

`ignoreCrown := true` applies s. 108(2): for Part IX (except s. 113), entities
are not affiliated by reason only that both are controlled by Her Majesty in
right of Canada or a province. It does not remove the link between Her Majesty
and an entity she controls, because that link does not depend on both being
controlled by her. This treats Her Majesty as an "entity or individual", as
ss. 2(4)(a) and 108(2) presuppose; the s. 2(1) definition of "entity" does not
name her. -/
def affiliated (g : Group) (a b : Nat) (ignoreCrown : Bool := false) : Bool :=
  if a == b then false else
  let ca := controlChain g defaultFuel a
  let cb := controlChain g defaultFuel b
  ca.any (fun x => cb.contains x && !(ignoreCrown && isCrownId g x && x != a && x != b))

/-- Affiliation as used in Part IX other than s. 113 (s. 108(2)). -/
def affiliatedPartIX (g : Group) (a b : Nat) : Bool := affiliated g a b true

/-- Affiliation as used in s. 113 (s. 108(2) does not apply there). -/
def affiliatedS113 (g : Group) (a b : Nat) : Bool := affiliated g a b false

/-- Every member of `g` affiliated with `party` for Part IX purposes. -/
def affiliatesOf (g : Group) (party : Nat) : List Nat :=
  (g.filter (fun n => affiliatedPartIX g party n.id)).map (fun n => n.id)

/-- s. 113(a): all the parties are affiliates of each other. -/
def allAffiliatesOfEachOther (g : Group) (parties : List Nat) : Bool :=
  parties.all (fun a => parties.all (fun b => a == b || affiliatedS113 g a b))

end CanadaMergers.CompetitionAct
