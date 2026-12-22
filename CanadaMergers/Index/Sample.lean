import CanadaMergers.Index.Basic
import CanadaMergers.CompetitionAct.PartIX
namespace CanadaMergers.Index
open CanadaMergers.CompetitionAct
def sample : List Rule := [
  { id := "CA-108-3", provision := "108(3)", kind := .definition,
    quote := "Saturday",
    code := [``PartIX.check], inputs := [``PartIX.Deal.parties] },
  { id := "CA-109-9", provision := "109(1)", kind := .applicationGate,
    quote := "these words are not there", code := [``PartIX.check] }]
end CanadaMergers.Index
