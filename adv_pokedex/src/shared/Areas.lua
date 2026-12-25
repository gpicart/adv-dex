-- The ways of meeting wild Pokemon that the game keeps in its encounter
-- tables: the table each is in, where it starts there, and the odds of each
-- slot (pret ENCOUNTER_CHANCE_*).
return {
  { key = "land", field = "land", from = 1, odds = { 20, 20, 10, 10, 10, 10, 5, 5, 4, 4, 1, 1 } },
  { key = "water", field = "water", from = 1, odds = { 60, 30, 5, 4, 1 } },
  { key = "rocks", field = "rocks", from = 1, odds = { 60, 30, 5, 4, 1 } },
  { key = "old", field = "fishing", from = 1, odds = { 70, 30 } },
  { key = "good", field = "fishing", from = 3, odds = { 60, 20, 20 } },
  { key = "super", field = "fishing", from = 6, odds = { 40, 40, 15, 4, 1 } },
}
