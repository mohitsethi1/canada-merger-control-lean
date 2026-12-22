/-!
# Common building blocks

Money, shares and percentages used by every other module.

Nothing in this file states a rule of law. It only fixes how numbers are
represented so that the legal rules elsewhere can be stated exactly.
-/

namespace CanadaMergers

/-- An amount in Canadian dollars, in whole dollars.

The Notifiable Transactions Regulations (SOR/87-348, ss. 4(3), 5(3)) and the
Investment Canada Regulations (SOR/85-611, ss. 3.1(7), 3.3(4), 3.4(7), 3.5(4))
require amounts to be expressed in Canadian dollars. Currency conversion is
an input: convert at the rate the regulation names before entering a figure. -/
abbrev CAD := Nat

/-- One million dollars. -/
def million : CAD := 1000000

/-- One billion dollars. -/
def billion : CAD := 1000000000

/-- A share or proportion, written as the fraction `num / den`
(for example a voting interest of 3,500 votes out of 10,000). -/
structure Share where
  num : Nat
  den : Nat
  deriving Repr, DecidableEq, BEq

namespace Share

/-- A share given as a whole percentage. -/
def pct (p : Nat) : Share := ⟨p, 100⟩

/-- A share is well formed when its denominator is not zero and it is not
more than the whole. Every comparison below is false for a malformed share,
so a typing slip such as `⟨5, 0⟩` cannot pass a threshold test. -/
def valid (s : Share) : Bool := s.den != 0 && s.num ≤ s.den

/-- `s` is more than `p` per cent. -/
def gtPct (s : Share) (p : Nat) : Bool := s.valid && s.num * 100 > p * s.den

/-- `s` is at least `p` per cent. -/
def gePct (s : Share) (p : Nat) : Bool := s.valid && s.num * 100 ≥ p * s.den

/-- `s` is more than the fraction `n / d`. -/
def gtFrac (s : Share) (n d : Nat) : Bool := s.valid && s.num * d > n * s.den

/-- `s` is at least the fraction `n / d`. -/
def geFrac (s : Share) (n d : Nat) : Bool := s.valid && s.num * d ≥ n * s.den

/-- `s` is a majority (more than one half). -/
def isMajority (s : Share) : Bool := gtFrac s 1 2

/-- `s` is exactly one half. -/
def isHalf (s : Share) : Bool := s.valid && s.num * 2 == s.den

end Share

/-- A note attached to a result: the provision relied on and what it did.
Results carry these so that every conclusion can be traced to its source. -/
structure Note where
  cite : String
  text : String
  deriving Repr

instance : ToString Note := ⟨fun n => s!"[{n.cite}] {n.text}"⟩

end CanadaMergers
