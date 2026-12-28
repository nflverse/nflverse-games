# the history of the package is valid and no file changed by accident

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
      fixed_1999.csv ed423cae22ef946907a69c8846238605
      fixed_2000.csv 0bdae0c24852e6f764ed195dc13519f5
      fixed_2001.csv 5eb46f8a59629d4026b7e62297644a85
      fixed_2002.csv 75341ed43891e7dc893cd2c49ed7058a
      fixed_2003.csv ee3ae69e9be9272298c6f8353bc6c26e
      fixed_2004.csv 6d12484daee9169fcba61e9057493ffe
      fixed_2005.csv 7ffe4b6d76c322f341315ab709b6de41
      fixed_2006.csv bd715f2a920efcb5b51958841dc088c6
      fixed_2007.csv a67dc98c2017b36f825212c44b6014ec
      fixed_2008.csv dc43e51d5889bcf2962bcddfa5c6ba92
      fixed_2009.csv 23a4052d255c45a6e22480a36b3e6881
      fixed_2010.csv 182b7e66457862031ad862003a79e640
      fixed_2011.csv 68dedf782f6c681db5accf0fc1e09518
      fixed_2012.csv 8001db532c97fc877e59cc65faef8672
      fixed_2013.csv eb9b59d7aeca61fe611250db876f03da
      fixed_2014.csv d099b5b28880a7a4b14225a0042504d4
      fixed_2015.csv 2678af56cd18bb6bbb0528a222f5606e
      fixed_2016.csv 82edac453e64b5aacb340478fd7779c2
      fixed_2017.csv 24f4459431613723956ca84733fd24f3
      fixed_2018.csv 6a5253be0e0aa1cac9641e63856836c5
      fixed_2019.csv 765dccd6481c433ee2fdc0d909ba8a34
      fixed_2020.csv 1acf742c941829cc2fb009e0739652ab
      fixed_2021.csv e8423dbcfee12a5c7766b3766c9d69f2
      fixed_2022.csv 0c7e86764787efbae07d55ba8b5949af
      fixed_2023.csv d59158aabaea727489ca9bf166878b3f
      fixed_2024.csv e0bdc64e1ddc20325fc1278e62fee3ca
      fixed_2025.csv c92c8d3a8a7c0f9e66f62d55bdc50dc5

# history_load() fails if a season or the columns are wrong

    Code
      file.copy(file.path(dir, "fixed_2000.csv"), file.path(dir, "fixed_2002.csv"))
    Output
      [1] TRUE
    Code
      history_load(dir)
    Condition
      Error:
      ! Invalid history: missing seasons, duplicated game_id, missing or duplicated gsis
    Code
      file.remove(file.path(dir, c("fixed_2000.csv", "fixed_2002.csv")))
    Output
      [1] TRUE TRUE
    Code
      history_load(dir)
    Condition
      Error:
      ! Invalid history: missing seasons
    Code
      writeLines(sub("surface", "grass", first), file.path(dir, "fixed_1999.csv"))
      history_load(dir)
    Condition
      Error:
      ! Can't read fixed_1999.csv: not all columns named in 'colClasses' exist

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

# history_freeze() writes both files and drops the fixes

    Code
      freeze(2022)
    Condition
      Error:
      ! Season 2022 isn't the next one to freeze.
    Code
      freeze(2020)
    Condition
      Error:
      ! Season 2020 isn't the next one to freeze.
    Code
      freeze(games = replace(core, "home_score", list(c(13L, NA))))
    Condition
      Error:
      ! Invalid games:
      * incomplete result: 2021_02_LV_KC
      * overtime without result or the other way round: 2021_02_LV_KC
    Code
      freeze(games = history_freeze_unplayed())
    Condition
      Error:
      ! Season 2021 isn't complete. Missing: result.
    Code
      freeze(games = history_freeze_next())
    Condition
      Error:
      ! There are games of other seasons.
    Code
      freeze(gamebook = gamebook_empty())
    Condition
      Error:
      ! Season 2021 isn't complete. Missing: the gamebook of the Super Bowl.
    Code
      freeze(last = merge_history())
    Condition
      Error:
      ! The games differ from the published ones.

