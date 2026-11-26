# Download the TRAINING runs for one subject of OpenNeuro ds003720
# (Music Genre fMRI Dataset, Nakai, Koide-Majima & Nishimoto 2021).
# Files come from OpenNeuro's public S3 bucket, so no account is needed.
# 12 runs x ~514 MB = ~6.2 GB. Start with runs 1:2 if you just want to test.

sub  <- "sub-005" ## this is where you change the subject
runs <- 1:12
base <- "https://s3.amazonaws.com/openneuro.org/ds003720"
dest <- file.path("data", "raw", sub, "func") ## feel free to change the location,
## but be aware that you have to fix it in the next scripts.
dir.create(dest, recursive = TRUE, showWarnings = FALSE)
options(timeout = 60 * 60)   # big files: you will need up to 1 hour for each subject

stems <- sprintf("%s_task-Training_run-%02d", sub, runs)
files <- c(paste0(stems, "_events.tsv"),
           paste0(stems, "_bold.json"),
           paste0(stems, "_bold.nii"))

for (f in files) {
  out <- file.path(dest, f)
  if (file.exists(out)) next          # skip what you already have
  message("Downloading ", f)
  download.file(paste(base, sub, "func", f, sep = "/"), out, mode = "wb")
}

## this may run out of time, so you have to keep running the loop until 
## you have all files (3 tsv, json, nii x 12) per subject