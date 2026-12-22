import CanadaMergers.Common.Basic
import CanadaMergers.Common.Judgment
import CanadaMergers.ICA.Status

/-!
# Investment Canada Act — acquisition of control (s. 28)

- s. 28(1): the only ways a non-Canadian acquires control of a Canadian
  business (paragraphs (a), (b), (c) and subparagraphs (d)(i), (d)(ii)).
- s. 28(2)(b): direct control of an entity. Indirect control and associated
  entities (s. 28(2)(a), (c), (d)) are not modelled.
- s. 28(3): presumptions about acquisition of control.
- s. 28(4)–(6.3): ministerial determinations and declarations, taken as input.
-/

namespace CanadaMergers.ICA

open CanadaMergers

/-- s. 28(1): the manner in which control is acquired. -/
inductive Manner where
  /-- s. 28(1)(a): voting shares of a corporation incorporated in Canada
  carrying on the Canadian business -/
  | a
  /-- s. 28(1)(b): voting interests of a non-corporate entity carrying on the
  business or controlling an entity that does, with no acquisition of
  control of any corporation -/
  | b
  /-- s. 28(1)(c): all or substantially all of the assets used in carrying on
  the Canadian business -/
  | c
  /-- s. 28(1)(d)(i): voting interests of an entity that controls an entity in
  Canada carrying on the business, with no acquisition of control of a
  corporation incorporated outside Canada that controls it (for example, buying
  a Canadian holding corporation). Treated here as a direct acquisition, because
  s. 14(1)(b) applies the s. 14(3) limits to it. -/
  | dI
  /-- s. 28(1)(d)(ii): the same, where control of a corporation incorporated
  outside Canada is acquired (an indirect acquisition) -/
  | dII
  deriving Repr, DecidableEq, BEq

/-- s. 28(1): which manner applies, from plain facts. -/
structure AcquisitionFacts where
  /-- acquiring assets rather than voting interests -/
  assetDeal : Bool := false
  /-- s. 28(1)(c): the assets are "all or substantially all" of those used in
  the Canadian business (a judgment) -/
  allOrSubstantiallyAll : Finding := .undetermined
  /-- control of a corporation incorporated outside Canada that controls the
  entity in Canada is acquired (s. 28(1)(d)(ii)) -/
  acquiresForeignParentCorporation : Bool := false
  /-- the entity whose voting interests are acquired carries on the Canadian
  business itself (rather than controlling another entity that does). By default
  this is false if a foreign parent corporation is acquired, and true otherwise.
  If you set both to true for a corporation incorporated in Canada, `mannerOf`
  returns (a). -/
  acquiredEntityCarriesOnBusiness : Bool := !acquiresForeignParentCorporation
  acquiredEntityIsCorporation : Bool := true
  /-- matters only if the acquired entity is a corporation -/
  acquiredEntityIncorporatedInCanada : Bool := true
  /-- s. 28(1)(b): control of some corporation is acquired. By default this is
  true if the acquired entity is a corporation, if it controls another entity
  that carries on the business (assumed to be a corporation), or if a foreign
  parent corporation is acquired. Set it to false if no corporation is acquired. -/
  acquiresAnyCorporation : Bool :=
    acquiredEntityIsCorporation || !acquiredEntityCarriesOnBusiness || acquiresForeignParentCorporation
  deriving Repr

/-- Returns the manner, or `none` when the facts are not one of the s. 28(1)
manners (in which case, under s. 28(1), there is no acquisition of control of
a Canadian business). One example is buying the shares of a corporation
incorporated outside Canada that carries on the business itself through a
branch; Part IV.1 can still apply to it (s. 25.1(c)). An asset deal whose "all or substantially all" finding
is still undetermined also returns `none`; check `mannerUndetermined` first,
because that `none` means "not decided yet", not "no control". -/
def mannerOf (f : AcquisitionFacts) : Option Manner :=
  if f.assetDeal then
    if f.allOrSubstantiallyAll == .met then some .c else none
  else if f.acquiredEntityCarriesOnBusiness && f.acquiredEntityIsCorporation &&
          f.acquiredEntityIncorporatedInCanada then some .a
  else if !f.acquiresAnyCorporation then some .b
  else if f.acquiresForeignParentCorporation ||
          (!f.acquiredEntityCarriesOnBusiness && f.acquiredEntityIsCorporation &&
            !f.acquiredEntityIncorporatedInCanada) then some .dII
    -- the second case: the acquired entity is itself a corporation incorporated
    -- outside Canada that controls the entity carrying on the business
  else if f.acquiredEntityCarriesOnBusiness then none
    -- carries on the business itself, and is either a corporation incorporated
    -- outside Canada or a non-corporate entity acquired together with control of
    -- a corporation: not within (a), (b) or (d)
  else some .dI

/-- True when `mannerOf` cannot answer yet: an asset deal with the "all or
substantially all" finding (s. 28(1)(c)) undetermined. -/
def mannerUndetermined (f : AcquisitionFacts) : Bool :=
  f.assetDeal && f.allOrSubstantiallyAll == .undetermined

/-- s. 14(1): direct acquisitions are those under s. 14(1)(a) and (b)
(manners (a), (b), (c), (d)(i)); indirect acquisitions are (d)(ii). -/
def Manner.isIndirect : Manner → Bool
  | .dII => true
  | _ => false

/-- s. 28(2)(b): an entity controls another entity directly where it owns a
majority of the voting interests, or, for a corporation, owns less than a
majority but controls it in fact through ownership of one-third or more of
its voting shares. -/
def controlsDirectly (kind : EntityKind) (owned : Share) (controlsInFact : Finding) : Finding :=
  if owned.isMajority then .met
  else if kind == .corporation && owned.geFrac 1 3 then controlsInFact
  else .notMet

/-- s. 28(3), with any ministerial determination or declaration under
s. 28(4), (4.1), (5), (6.1) or (6.2) taking precedence. A determination under
s. 28(4.1) is made for the purposes of Part IV.1 only, so do not enter it when
testing for notification or net benefit review (Parts III and IV).

`acquired` is the voting interests (or undivided ownership interests in voting
shares) held after the acquisition. Use this only where the acquirer did not
already control the entity: the function does not test that, and returns `.met`
for a majority holder who buys more. `notControlledInFact` is whether it can
be established that, on the acquisition, the corporation is not controlled in
fact by the acquirer through the ownership of voting shares (s. 28(3)(c)). -/
def acquiresControl (kind : EntityKind) (acquired : Share)
    (notControlledInFact : Finding := .undetermined)
    (ministerial : Option Bool := none) : Finding :=
  match ministerial with
  | some true => .met
  | some false => .notMet
  | none =>
    if acquired.isMajority then .met                        -- s. 28(3)(a)
    else if kind != .corporation then .notMet               -- s. 28(3)(b)
    else if acquired.geFrac 1 3 then                        -- s. 28(3)(c)
      if notControlledInFact == .met then .notMet else .met
    else .notMet                                            -- s. 28(3)(d)

/-- Which provision applied, for the report. Pass the same `ministerial` value
as for `acquiresControl`: s. 28(3) is subject to s. 28(4) to (5), (6.1) and
(6.2). -/
def acquiresControlCite (kind : EntityKind) (acquired : Share)
    (ministerial : Option Bool := none) : String :=
  match ministerial with
  | some true => "s. 28(4) to (5), (6.1), (6.2): determined or declared to be an acquisition of control"
  | some false => "s. 28(4) to (5), (6.1), (6.2): determined or declared not to be an acquisition of control"
  | none =>
    if acquired.isMajority then "s. 28(3)(a): deemed acquisition of control"
    else if kind != .corporation then "s. 28(3)(b): deemed not an acquisition of control"
    else if acquired.geFrac 1 3 then "s. 28(3)(c): presumed acquisition of control unless not controlled in fact"
    else "s. 28(3)(d): deemed not an acquisition of control"

end CanadaMergers.ICA
