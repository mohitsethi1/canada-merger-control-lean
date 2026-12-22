/-!
# Index of rules

One record for each rule: where it is, its exact words, and the definitions that
apply it. Lean checks that every name in `code` and `inputs` exists.
`tools/check_index.py` checks that every quotation is word for word in `source/`
and that every section there is indexed or listed in `leftOut`.
-/

namespace CanadaMergers.Index

/-- The kind of rule. -/
inductive Kind where
  | duty
  | prohibition
  | permission
  | power
  | definition
  | penalty
  | exemption
  | applicationGate
  | saving
  deriving Repr, DecidableEq

structure Rule where
  /-- `CA` Competition Act, `NTR` Notifiable Transactions Regulations, `ICA`
  Investment Canada Act, `ICR` Investment Canada Regulations, `NSR` National
  Security Review of Investments Regulations; then the provision. -/
  id : String
  provision : String
  kind : Kind
  /-- The operative words. " ... " marks words left out. -/
  quote : String
  /-- The definitions that apply the rule. -/
  code : List Lean.Name := []
  /-- The facts or findings you supply. -/
  inputs : List Lean.Name := []
  /-- Only where the words leave a point open or the code has a limit. -/
  note : String := ""
  deriving Repr

end CanadaMergers.Index
