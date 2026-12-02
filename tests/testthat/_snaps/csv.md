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

# csv_write() fails without changing the file

    Code
      csv_write(data.frame(a = "NA"), path)
    Condition
      Error:
      ! x.csv wouldn't give the same values.
    Code
      csv_write(data.frame(a = "new"), blocked)
    Condition
      Error:
      ! Can't write blocked.

# csv_write() needs a UTF-8 locale

    Code
      csv_write(data.frame(a = 1L), path)
    Condition
      Error:
      ! Writing a csv file needs a UTF-8 locale.

