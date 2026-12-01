# csv_fail() doesn't show URLs

    Code
      csv_fail("a/x.csv", "cannot open URL 'https://example.com/y?jwt=secret'")
    Condition
      Error:
      ! Can't read x.csv: cannot open URL '<URL>
    Code
      csv_fail("https://example.com/x.csv", "unexpected columns")
    Condition
      Error:
      ! Can't read x.csv: unexpected columns

