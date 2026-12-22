import CanadaMergers.Index.PartIX
import CanadaMergers.Index.PartVIII
import CanadaMergers.Index.InvestmentCanadaAct
import CanadaMergers.Index.InvestmentRegulations

/-! The whole index. See `CanadaMergers/Index/Basic.lean`. -/

namespace CanadaMergers.Index

def rules : List Rule := partVIII ++ partIX ++ investmentCanadaAct ++ investmentRegulations

/-- Sections in `source/` with no rule here: administration, transitional
provisions, or rules that are not modelled. -/
def leftOut : List String := leftOutPartVIII ++ leftOutPartIX ++ leftOutICA ++ leftOutRegulations

end CanadaMergers.Index
