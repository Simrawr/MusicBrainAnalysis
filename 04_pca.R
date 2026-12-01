# PCA for one subject at a time
# Question: what causes the biggest differences between clips: genre, or run?

sub <- "sub-004"   # change this for each subject
set.seed(2026)

# --- Load the data ---
d <- readRDS(file.path("data", "processed", paste0("features_", sub, ".rds")))
X <- d$X                          # rows = clips, columns = voxels
genre <- factor(d$events$genre)   # genre of each clip
run <- factor(d$events$run)       # run (session) of each clip
dim(X)                            # 480 clips x (number of voxels)


# --- Run PCA ---
# center = TRUE subtracts each voxel's mean.
pca <- prcomp(X, center = TRUE, scale. = FALSE)
 
# --- How much variance does each component explain? ---
var_exp <- pca$sdev^2 / sum(pca$sdev^2)
round(var_exp[1:10], 3)           # first 10 components
sum(var_exp[1:10])                # total for the first 10
 
# Folder for this subject's plots
dir.create(file.path("output", sub), recursive = TRUE, showWarnings = FALSE)

# Scree plot
png(file.path("output", sub, "pca_scree.png"), width = 700, height = 500)
plot(var_exp[1:20], type = "b", pch = 19,
     xlab = "Principal component", ylab = "Proportion of variance explained",
     main = paste(sub, "- scree plot"))
dev.off()
 
# --- Where in the brain are PC1 and PC2? ----------------------------------------------
# Put each voxel's weight back at its spot in the brain and show the middle slice.
w <- array(0, dim(d$mask)); w[d$mask] <- abs(pca$rotation[, 1])
z <- dim(w)[3] %/% 2
png(file.path("output", sub, "pca_weights.png"), width = 600, height = 600)
image(w[, , z], col = hcl.colors(64, "Inferno"), main = paste(sub, "- PC1 weights, middle slice"))
dev.off()

# --- Put the scores in a data frame ---
df <- data.frame(genre = genre, run = run,
                 PC1 = pca$x[, 1], PC2 = pca$x[, 2])
head(df)
 
# --- Plot PC1 vs PC2, colored by genre ---
genre_colors <- rainbow(10)
png(file.path("output", sub, "pca_by_genre.png"), width = 700, height = 600)
plot(df$PC1, df$PC2, col = genre_colors[df$genre], pch = 19,
     xlab = "PC1", ylab = "PC2", main = paste(sub, "- clips colored by genre"))
legend("topright", legend = levels(df$genre), col = genre_colors, pch = 19, cex = 0.8)
dev.off()
 
# --- Plot PC1 vs PC2, colored by run ---
run_colors <- rainbow(12)
png(file.path("output", sub, "pca_by_run.png"), width = 700, height = 600)
plot(df$PC1, df$PC2, col = run_colors[df$run], pch = 19,
     xlab = "PC1", ylab = "PC2", main = paste(sub, "- clips colored by run"))
legend("topright", legend = levels(df$run), col = run_colors, pch = 19, cex = 0.8)
dev.off()
 
# --- Average position of each genre ---
# If the genre averages are far apart, genres separate on these components
aggregate(cbind(PC1, PC2) ~ genre, data = df, FUN = mean)
 
# --- Does PC1 reflect genre or run? ---
# R-squared = share of PC1's variation explained by genre (or by run)
r2_genre <- summary(lm(PC1 ~ genre, data = df))$r.squared
r2_run   <- summary(lm(PC1 ~ run, data = df))$r.squared
round(c(genre = r2_genre, run = r2_run), 3)
 
# Save the numbers for later
saveRDS(list(var_exp = var_exp, scores = df, r2_genre = r2_genre, r2_run = r2_run),
        file.path("output", sub, "pca_results.rds"))
 

#Extra tests after seeing PCA Results
df$onset <- d$events$onset                    # when each clip started in its run
plot(df$onset, df$PC1, pch = 19,
     xlab = "Clip start time in run (s)", ylab = "PC1")
summary(lm(PC1 ~ poly(onset, 3), data = df))$r.squared

df$run[abs(df$PC1) > 100]
summary(lm(PC2 ~ genre, data = df))$r.squared

