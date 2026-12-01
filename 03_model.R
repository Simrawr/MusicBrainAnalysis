# Decode music genre from voxel responses with elastic-net multinomial regression.
library(glmnet)

sub <- "sub-005"
d   <- readRDS(file.path("data", "processed", paste0("features_", sub, ".rds")))
X   <- d$X
y   <- factor(d$events$genre)
run <- d$events$run
dim(X); table(y)

# Leave-one-run-out CV: folds are runs, never random rows.
# (Clips in the same run share drift, motion and scanner state.)
set.seed(2026)
cvfit <- cv.glmnet(X, y, family = "multinomial", type.multinomial = "grouped",
                   alpha = 0.5, foldid = run, type.measure = "class", keep = TRUE)

od <- file.path("output", sub)
dir.create(od, recursive = TRUE, showWarnings = FALSE)
png(file.path(od, "cv_curve.png"), width = 700, height = 500)
plot(cvfit)
dev.off()

i_min <- which(cvfit$lambda == cvfit$lambda.min)
acc   <- 1 - cvfit$cvm[i_min]
cat(sprintf("CV accuracy at lambda.min: %.3f (chance = %.2f)\n", acc, 1 / nlevels(y)))

# Confusion matrix from the held-out (pre-validated) predictions
cnf <- confusion.glmnet(cvfit$fit.preval, newy = y, family = "multinomial")[[i_min]]
print(cnf)

# Accuracy for each held-out run
pred <- levels(y)[apply(cvfit$fit.preval[, , i_min], 1, which.max)]
acc_by_run <- tapply(pred == y, run, mean)
round(acc_by_run, 2)

# How many voxels did the model use? (grouped penalty: same voxels for all genres)
B <- do.call(cbind, lapply(coef(cvfit, s = "lambda.min"), function(b) as.vector(b)[-1]))
used <- rowSums(B != 0) > 0
cat("Voxels with nonzero weights:", sum(used), "of", ncol(X), "\n")

# Where are they? Put the weight size back into the brain mask and look at a slice
w <- array(0, dim(d$mask)); w[d$mask] <- sqrt(rowSums(B^2))
png(file.path(od, "weights_slice.png"), width = 600, height = 600)
z <- which.max(apply(w, 3, sum))
image(w[, , z], col = hcl.colors(64, "Inferno"), main = "|weights|, slice with most weight")
dev.off()

saveRDS(list(cvfit = cvfit, accuracy = acc, confusion = cnf, acc_by_run = acc_by_run,
             n_voxels = ncol(X), n_used = sum(used), pred = pred, y = y),
        file.path(od, "model_results.rds"))


# Is the accuracy better than chance?
binom.test(sum(pred == y), length(y), p = 0.10)

# Shuffle test: accuracy when genre labels are scrambled
set.seed(2026)                     
null_acc <- c()
for (i in 1:1000) {
  null_acc <- c(null_acc, mean(pred == sample(y)))
}
max(null_acc)                      # best accuracy from random labels
mean(null_acc >= acc)              # p-value: share of shuffles that beat the real model

# Simpler model: voxels used and accuracy at lambda.1se
i_1se <- which(cvfit$lambda == cvfit$lambda.1se)
cvfit$nzero[i_1se]
1 - cvfit$cvm[i_1se]