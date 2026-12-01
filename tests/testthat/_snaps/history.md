# the history of the package is valid and was never edited

    Code
      writeLines(md5)
    Output
      1999.csv 6729ba8ef26956329807c9cda07bf085
      2000.csv 5a54add564a03a28b44ff9791a71a234
      2001.csv 18ba14578132a01dc7aa0cc35c180bfe
      2002.csv 9c61a825209ba0fb9bfd09ff89a7ee0c
      2003.csv be54218bc409cc1258a70f23deaba41b
      2004.csv c3284f8fd1a5a5c95a8abaf2ee5cb815
      2005.csv b690f4940ad0194c6ce6c0cdd7c9c723
      2006.csv 74ec33c6f9ef4d6d747001ae319f8612
      2007.csv 7950b2c8083a72f27cf878bae844a07d
      2008.csv 1e33797219387a5ec406e7e5aee34cac
      2009.csv 4afa88ce4694bfee50cbd209e5e6875f
      2010.csv 37f15fc7d831f79952b7e682d6079d4a
      2011.csv 043935a290e945ec0bd78bc7335235a1
      2012.csv 0bc76dc1c8695e279ba213909271cbde
      2013.csv b6b52b6bed67cebec962c380ef65a86f
      2014.csv de6c7ce6b9560909eeb22794ac3af5a5
      2015.csv a4811d17700e6120f79b2dd5a447aa2a
      2016.csv ca871d339e8fe507e61f3c7f3dce9095
      2017.csv 4660ce9c287d482d7de939323031a635
      2018.csv f53e09d1b29413b886867a26a1c50db4
      2019.csv 63508fcb31407dd0aa2ec48dbbc9665f
      2020.csv d7a9dc336bcc6a6df97d66e1c7c2d0df
      2021.csv 0243482ec18fd2713a3d753c7812f09b
      2022.csv dffc5fa04c8da1c2e81c01932d601f51
      2023.csv 941a877b6ffab1b6ee00e39c2da14ee8
      2024.csv 607a81e5de804e22afd0b2691b63d94c
      2025.csv 9f03366e1c073120fe0698636b005e70

# history_load() fails if a season or the columns are wrong

    Code
      file.copy(file.path(dir, "2000.csv"), file.path(dir, "2002.csv"))
    Output
      [1] TRUE
    Code
      history_load(dir)
    Condition
      Error:
      ! Invalid history: missing seasons, duplicated game_id, missing or duplicated gsis
    Code
      file.remove(file.path(dir, c("2000.csv", "2002.csv")))
    Output
      [1] TRUE TRUE
    Code
      history_load(dir)
    Condition
      Error:
      ! Invalid history: missing seasons
    Code
      writeLines(sub("surface", "grass", first), file.path(dir, "1999.csv"))
      history_load(dir)
    Condition
      Error:
      ! Can't read 1999.csv: not all columns named in 'colClasses' exist

# history_validate() reports every problem

    Code
      games <- history_fixture()
      history_validate(games[-1, ], 1999:2001)
    Condition
      Error:
      ! Invalid history: missing seasons
    Code
      history_validate(games, 1999:2002)
    Condition
      Error:
      ! Invalid history: missing seasons
    Code
      games$gsis[2] <- NA
      games$result[3] <- NA
      games$game_id[2] <- games$game_id[1]
      history_validate(games, 1999:2001)
    Condition
      Error:
      ! Invalid history: duplicated game_id, missing or duplicated gsis, games that aren't final
    Code
      games <- history_fixture()
      games$gsis[2] <- 1L
      history_validate(games, 1999:2001)
    Condition
      Error:
      ! Invalid history: missing or duplicated gsis

