library(readr)
library(dplyr)
library(purrr)

sub <- "sub-005"
raw <- file.path("data", "raw", sub, "func")

read_events <- function(run) {
  f <- file.path(raw, sprintf("%s_task-Training_run-%02d_events.tsv", sub, run))
  read_tsv(f, show_col_types = FALSE) |>
    mutate(run = run)
}

events_all <- map_dfr(1:12, read_events)
nrow(events_all)                      # 492 = 12 runs x 41 clips

# Labels have stray quotes, and some are missing one ('classical vs classical')
count(events_all, genre)
events_all <- events_all |> mutate(genre = gsub("'", "", genre))

# The first clip of each run (onset 0) repeats the last clip of the previous run,
# and falls in the scanner warm-up. Drop it: 12 x 40 = 480 unique clips.
events <- events_all |> filter(onset > 0)
stopifnot(nrow(events) == 480)
count(events, genre)                  # balanced: 48 per genre
count(events, track, genre) |> filter(n > 1)   # no repeated clips left

dir.create(file.path("data", "processed"), showWarnings = FALSE)
saveRDS(events, file.path("data", "processed", paste0("events_", sub, ".rds")))
