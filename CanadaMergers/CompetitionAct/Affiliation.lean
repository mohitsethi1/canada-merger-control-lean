import CanadaMergers.Common.Basic

/-!
# Competition Act — control, subsidiaries and affiliation (s. 2(2)–(4))

Source: Competition Act, R.S.C. 1985, c. C-34, s. 2, current to 2026-11-29
(source/competition-act-s2-and-part-VIII-mergers.md).

You describe a corporate group as a list of members, each naming the entities
or individuals that control it (see `Node`). The control tests of s. 2(4) are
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

/-- A member of a corporate group. `controllers` are the ids of every entity or
individual that controls this member under s. 2(4), counting what it holds through
its subsidiaries (for example, 30% of the votes itself and 30% through a
subsidiary). There is usually one, but there can be more: under s. 2(4)(c), for
example, one holder may be entitled to more than 50% of the profits and another to
more than 50% of the assets on dissolution. You can leave out one that controls
this member only by controlling another controller listed here. List every
individual and the Crown as a member too, with the flag below: an id that is not
listed is treated as an ordinary entity. -/
structure Node where
  id : Nat
  controllers : List Nat := []
  /-- Her Majesty in right of Canada or a province (relevant to s. 108(2)). -/
  isCrown : Bool := false
  isIndividual : Bool := false
  deriving Repr

abbrev Group := List Node

/-- Everything reached from `seen` by following `step`. `fuel` bounds the number
of rounds. -/
def reach (step : Nat → List Nat) : Nat → List Nat → List Nat
  | 0, seen => seen
  | fuel + 1, seen =>
    match (seen.flatMap step).filter (fun i => !seen.contains i) with
    | [] => seen
    | next => reach step fuel (seen ++ next.eraseDups)

def controllersOf (g : Group) (i : Nat) : List Nat :=
  (g.filter (·.id == i)).flatMap (·.controllers)

def controlledBy (g : Group) (i : Nat) : List Nat :=
  (g.filter (·.controllers.contains i)).map (·.id)

/-- s. 2(4): `a` controls `b`, directly or through others. -/
def controls (g : Group) (a b : Nat) : Bool :=
  a != b && (reach (controllersOf g) (g.length + 1) [b]).contains a

def isIndividualId (g : Group) (i : Nat) : Bool := g.any (fun n => n.id == i && n.isIndividual)

def isCrownId (g : Group) (i : Nat) : Bool := g.any (fun n => n.id == i && n.isCrown)

/-- s. 2(3): `a` is a subsidiary of the entity `b` if `b` controls it. An
individual is not an entity (s. 2(1)), so the answer is false if `b` is marked
`isIndividual`. -/
def isSubsidiaryOf (g : Group) (a b : Nat) : Bool := !isIndividualId g b && controls g b a

/-- s. 2(2). Two members are affiliated if one controls the other (paras. (a),
(c)). Two entities are also affiliated if the same entity or individual controls
both (para. (a)), or if each is affiliated with the same entity (para. (b)). So
two entities are affiliated whenever a chain of control links, followed up or
down, joins them. An individual is affiliated only with the entities that
individual controls (para. (c)). The code limits the Crown in the same way
(CHOICES.md, item 4).

`ignoreCrown := true` applies s. 108(2): for Part IX (except s. 113), entities
are not affiliated by reason only that both are controlled by Her Majesty in
right of Canada or a province. It does not remove the link between Her Majesty
and an entity she controls, because that link does not depend on both being
controlled by her (CHOICES.md, item 4). -/
def affiliated (g : Group) (a b : Nat) (ignoreCrown : Bool := false) : Bool :=
  let notEntity (i : Nat) := isIndividualId g i || isCrownId g i
  if a == b then false
  else if controls g a b || controls g b a then true
  else if notEntity a || notEntity b then false
  else
    let step (i : Nat) : List Nat :=
      if ignoreCrown && isCrownId g i then [] else controllersOf g i ++ controlledBy g i
    (reach step (2 * g.length + 1) [a]).contains b

/-- Affiliation as used in Part IX other than s. 113 (s. 108(2)). -/
def affiliatedPartIX (g : Group) (a b : Nat) : Bool := affiliated g a b true

/-- Affiliation as used in s. 113 (s. 108(2) does not apply there). -/
def affiliatedS113 (g : Group) (a b : Nat) : Bool := affiliated g a b false

/-- s. 113(a): all the parties are affiliates of each other. -/
def allAffiliatesOfEachOther (g : Group) (parties : List Nat) : Bool :=
  parties.all (fun a => parties.all (fun b => a == b || affiliatedS113 g a b))

end CanadaMergers.CompetitionAct
