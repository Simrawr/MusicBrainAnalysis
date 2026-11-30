# From raw 4D BOLD images to one row of voxel responses per music clip.
library(RNifti)
library(dplyr)

sub <- "sub-005"
raw <- file.path("data", "raw", sub, "func")
TR  <- 1.5    # seconds, from the _bold.json files ("RepetitionTime")
dur <- 15     # clip duration, seconds
hrf_lag <- 3  # rough delay, seconds

events <- readRDS(file.path("data", "processed", paste0("events_", sub, ".rds")))

# Provided helper: average 2x2x2 blocks of voxels (2 mm -> 4 mm voxels).
# Cuts the number of voxels by 8 and smooths out some noise and small head motion.
ds2 <- function(a) {
  odd <- c(TRUE, FALSE); even <- c(FALSE, TRUE)
  a <- a[odd, , , , drop = FALSE] + a[even, , , , drop = FALSE]
  a <- a[, odd, , , drop = FALSE] + a[, even, , , drop = FALSE]
  a <- a[, , odd, , drop = FALSE] + a[, , even, , drop = FALSE]
  a / 8
}

read_run <- function(run) {
  f <- file.path(raw, sprintf("%s_task-Training_run-%02d_bold.nii", sub, run))
  ds2(as.array(readNifti(f)))
}

# --- 1. Brain mask from the mean image of run 1 ---------------------------------
a1 <- read_run(1)
dim(a1)                                        # 48 48 34 410
nT <- dim(a1)[4]
mean_img <- array(rowMeans(matrix(a1, ncol = nT)), dim(a1)[1:3])
mask <- mean_img > 0.3 * quantile(mean_img, 0.99)
sum(mask)                                      # voxels kept
z <- dim(mean_img)[3] %/% 2                  # a middle slice
image(mean_img[, , z], col = gray.colors(64))
image(mask[, , z], col = c(NA, "red"), add = TRUE)

# --- 2. One run -> clip-by-voxel matrix ----------------------------------------
process_run <- function(a, onsets, mask) {
  nT <- dim(a)[4]
  Y  <- t(matrix(a, ncol = nT)[as.vector(mask), ])   # time x voxel
  # remove slow scanner drift (cubic trend), then z-score each voxel
  trend <- cbind(1, poly(seq_len(nT), 3))
  Y <- qr.resid(qr(trend), Y)
  Y <- scale(Y)
  Y[is.na(Y)] <- 0                                   # constant voxels
  # average the volumes acquired during each clip, shifted by the lag
  t_vol <- (seq_len(nT) - 1) * TR
  t(sapply(onsets, function(o) {
    keep <- t_vol >= o + hrf_lag & t_vol < o + dur + hrf_lag
    colMeans(Y[keep, , drop = FALSE])
  }))
}

# --- 3. Loop over runs (one at a time to save memory) --------------------------
X <- vector("list", 12)
for (r in 1:12) {
  a <- if (r == 1) a1 else read_run(r)
  if (r == 1) rm(a1)
  ev <- filter(events, run == r)
  X[[r]] <- process_run(a, ev$onset, mask)
  rm(a); invisible(gc())
  message("run ", r, ": ", nrow(X[[r]]), " clips x ", ncol(X[[r]]), " voxels")
}
X <- do.call(rbind, X)
stopifnot(nrow(X) == nrow(events))
dim(X)

saveRDS(list(X = X, events = events, mask = mask),
        file.path("data", "processed", paste0("features_", sub, ".rds")))
