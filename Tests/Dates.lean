import CanadaMergers.Common.Date

/-! Tests for the calendar arithmetic. Each `example` is checked when the
project builds; a wrong answer stops the build. -/

namespace Tests.Dates

open CanadaMergers

-- Round trip and known weekdays (0 = Sunday).
example : (Date.ofDays (Date.toDays ⟨2026, 6, 1⟩)) = ⟨2026, 6, 1⟩ := by decide
example : (⟨2026, 6, 1⟩ : Date).weekday = 1 := by decide      -- Monday
example : (⟨2026, 7, 1⟩ : Date).weekday = 3 := by decide      -- Wednesday
example : (⟨2026, 10, 10⟩ : Date).weekday = 6 := by decide    -- Saturday
example : (⟨2026, 12, 25⟩ : Date).weekday = 5 := by decide    -- Friday
example : (⟨2024, 2, 29⟩ : Date).weekday = 4 := by decide     -- Thursday

-- Adding days across months and years.
example : (⟨2026, 6, 1⟩ : Date).addDays 30 = ⟨2026, 7, 1⟩ := by decide
example : (⟨2026, 3, 2⟩ : Date).addDays 45 = ⟨2026, 4, 16⟩ := by decide
example : (⟨2026, 12, 20⟩ : Date).addDays 15 = ⟨2027, 1, 4⟩ := by decide
example : (⟨2024, 2, 28⟩ : Date).addDays 1 = ⟨2024, 2, 29⟩ := by decide
example : (⟨2026, 3, 31⟩ : Date).addYears 1 = ⟨2027, 3, 31⟩ := by decide
example : (⟨2024, 2, 29⟩ : Date).addYears 1 = ⟨2025, 2, 28⟩ := by decide

-- Months back (used for the 15-month audited-statement window).
example : (⟨2026, 6, 30⟩ : Date).subMonths 15 = ⟨2025, 3, 30⟩ := by decide
-- Interpretation Act s. 28(c): February 2025 has no 31st, so its last day.
example : (⟨2026, 5, 31⟩ : Date).subMonths 15 = ⟨2025, 2, 28⟩ := by decide
-- Interpretation Act s. 26: Sunday September 13, 2026 moves to Monday; a Saturday
-- does not move; a listed holiday does.
example : (⟨2026, 9, 13⟩ : Date).lastDayS26 = ⟨2026, 9, 14⟩ := by decide +kernel
example : (⟨2026, 9, 12⟩ : Date).lastDayS26 = ⟨2026, 9, 12⟩ := by decide +kernel
example : (⟨2026, 12, 25⟩ : Date).lastDayS26 [⟨2026, 12, 25⟩] = ⟨2026, 12, 26⟩ := by decide +kernel

end Tests.Dates
