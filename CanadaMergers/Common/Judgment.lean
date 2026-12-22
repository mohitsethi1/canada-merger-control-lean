import CanadaMergers.Common.Basic

/-!
# Judgment inputs

Some statutory tests are open-textured: whether a merger is likely to lessen
competition substantially (Competition Act s. 92), whether an investment is
likely to be of net benefit to Canada (Investment Canada Act s. 21), whether
an investment could be injurious to national security (ICA s. 25.2, 25.3),
or whether an entity is "controlled in fact".

This library does not decide those questions. It takes the decision-maker's
(or your own) assessment as an explicit input, lists the statutory factors
that bear on it, and then applies the rule-like consequences mechanically.
-/

namespace CanadaMergers

/-- The state of an open-textured finding. -/
inductive Finding where
  /-- the decision-maker has found (or you assume) that the test is met -/
  | met
  /-- the decision-maker has found (or you assume) that the test is not met -/
  | notMet
  /-- no assessment yet -/
  | undetermined
  deriving Repr, DecidableEq, BEq

/-- A statutory factor that a decision-maker may or must consider. -/
structure Factor where
  cite : String
  text : String
  deriving Repr

/-- Your note on one factor, for a worked assessment. -/
structure FactorNote where
  cite : String
  note : String
  deriving Repr

end CanadaMergers
