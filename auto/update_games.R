# Run by the workflow. Logs of public repos are public, and backtraces can show
# URLs. Warnings become annotations of the run.
options(rlang_backtrace_on_error = "none")
pkgload::load_all(quiet = TRUE)
withCallingHandlers(
  release_update(),
  warning = function(w) {
    cat(
      "::warning::",
      gsub("[\r\n]+", " ", conditionMessage(w)),
      "\n",
      sep = ""
    )
    invokeRestart("muffleWarning")
  }
)
