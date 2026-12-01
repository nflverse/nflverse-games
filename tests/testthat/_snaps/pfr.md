# pfr_guess() doesn't guess without date or known team

    Code
      ids <- pfr_guess(rep("2026-09-13", 3), c("XX", "KC", "XX"))
    Condition
      Warning:
      Teams without PFR code: XX.

