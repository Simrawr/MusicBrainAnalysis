# Compare subjects
# Run after 03_model.R and 04_pca.R have been run for each subject.
# Subjects without results yet are skipped.

library(ggplot2)

subjects <- c("sub-001", "sub-002", "sub-003", "sub-004", "sub-005")

# One color per subject, used in every plot
subject_colors <- c("sub-001" = "#cad182",   
                    "sub-002" = "#feeac7",   
                    "sub-003" = "#f7b1b0",   
                    "sub-004" = "#d88180",   
                    "sub-005" = "#724319")   

# --- Collect each subject's results into two tables --------------------------------
summary_df <- data.frame()   # one row per subject
genre_df   <- data.frame()   # one row per subject per genre

for (s in subjects) {
  f_model <- file.path("output", s, "model_results.rds")
  f_pca   <- file.path("output", s, "pca_results.rds")
  if (!file.exists(f_model) | !file.exists(f_pca)) {
    message("Skipping ", s, ": results not found yet")
    next
  }

  res  <- readRDS(f_model)
  pca  <- readRDS(f_pca)
  y    <- res$y
  pred <- factor(res$pred, levels = levels(y))

  # 95% confidence interval for accuracy (from the binomial test)
  ci <- binom.test(sum(pred == y), length(y), p = 0.10)$conf.int

  summary_df <- rbind(summary_df, data.frame(
    subject      = s,
    accuracy     = mean(pred == y),
    ci_low       = ci[1],
    ci_high      = ci[2],
    voxels       = res$n_voxels,
    voxels_used  = res$n_used,
    PC1_variance = pca$var_exp[1],
    PC1_R2_genre = pca$r2_genre
  ))

  genre_acc <- tapply(pred == y, y, mean)     # accuracy for each genre
  genre_df  <- rbind(genre_df, data.frame(
    subject  = s,
    genre    = names(genre_acc),
    accuracy = as.vector(genre_acc)
  ))
}

# --- Summary table -----------------------------------------------------------------
summary_df
mean(summary_df$accuracy)      # average accuracy across subjects
write.csv(summary_df, file.path("output", "summary_by_subject.csv"), row.names = FALSE)

# =====================================================================================
# Plot 1: Accuracy for each subject, with 95% confidence intervals
# =====================================================================================
p1 <- ggplot(summary_df, aes(x = subject, y = accuracy, fill = subject)) +
  geom_col(width = 0.6) +
  geom_errorbar(aes(ymin = ci_low, ymax = ci_high), width = 0.15) +
  geom_hline(yintercept = 0.10, linetype = "dashed") +
  geom_text(aes(y = ci_high, label = paste0(round(100 * accuracy, 1), "%")),
            vjust = -0.7, fontface = "bold") +
  scale_fill_manual(values = subject_colors, guide = "none") +
  scale_y_continuous(labels = scales::percent, limits = c(0, 0.6)) +
  labs(title = "Genre prediction for each subject",
       subtitle = "Error bars: 95% confidence intervals. Dashed line: chance (10%)",
       x = NULL, y = "Accuracy") +
  theme_minimal(base_size = 10, base_family = "Sans") +
  theme(plot.title = element_text(face = "bold"))
p1
ggsave(file.path("output", "compare_accuracy.png"), p1, width = 9, height = 5.5, bg = "white")

# =====================================================================================
# Plot 2: Accuracy for each genre, for each subject (heatmap)
# Same pattern in every row = the brain treats genres the same way across people
# =====================================================================================
# Order genres from easiest to hardest (averaged over subjects)
genre_order <- names(sort(tapply(genre_df$accuracy, genre_df$genre, mean), decreasing = TRUE))
genre_df$genre <- factor(genre_df$genre, levels = genre_order)

p2 <- ggplot(genre_df, aes(x = genre, y = subject, fill = accuracy)) +
  geom_tile(color = "white") +
  geom_text(aes(label = round(100 * accuracy)), size = 4) +
  scale_fill_distiller(palette = "Spectral") +
  labs(title = "Identifiable Genres by Subject",
       subtitle = "% of each genre's clips predicted correctly (chance = 10%)",
       x = "Genres", y = NULL, fill = "Accuracy") +
  theme_minimal(base_size = 10, base_family = "Sans") +
  theme(axis.text.x = element_text(angle = 45, hjust = 1),
         plot.title = element_text(face = "bold")) 
p2
ggsave(file.path("output", "compare_genres.png"), p2, width = 10, height = 4.5, bg = "white")

# =====================================================================================
# Plot 3: PCA across subjects - how much of the biggest pattern is genre?
# =====================================================================================
p3 <- ggplot(summary_df, aes(x = subject, y = PC1_R2_genre, fill = subject)) +
  geom_col(width = 0.6) +
  geom_text(aes(label = paste0(round(100 * PC1_R2_genre, 1), "%")),
            vjust = -0.6, fontface = "bold") +
  scale_fill_manual(values = subject_colors, guide = "none") +
  scale_y_continuous(labels = scales::percent, limits = c(0, 0.2)) +
  labs(title = "Share of PC1 explained by genre (R-squared)",
       subtitle = "Does genre drive brain activity?",
       x = NULL, y = "R-squared") +
  theme_minimal(base_size = 10, base_family = "Sans") +
  theme(plot.title = element_text(face = "bold"))
p3
ggsave(file.path("output", "compare_pca.png"), p3, width = 9, height = 5.5, bg = "white")

# =====================================================================================
# Plot 4: PCA for every subject, one panel each, colored by genre
# =====================================================================================
pca_all <- data.frame()

for (s in subjects) {
  f_pca <- file.path("output", s, "pca_results.rds")
  if (!file.exists(f_pca)) next          # skip subjects without results

  pca <- readRDS(f_pca)
  df  <- pca$scores
  # Panel title: subject name plus how much variance PC1 and PC2 explain
  df$panel <- paste0(s, "  (PC1 ", round(100 * pca$var_exp[1], 1), "%, PC2 ",
                     round(100 * pca$var_exp[2], 1), "%)")
  pca_all <- rbind(pca_all, df[, c("panel", "genre", "PC1", "PC2")])
}

p4 <- ggplot(pca_all, aes(x = PC1, y = PC2, color = genre)) +
  geom_point(alpha = 0.5) +
  facet_wrap(~ panel, scales = "free", ncol = 3) +
  scale_color_brewer(palette = "Paired") +
  labs(title = "PCA by Genre",
       subtitle = "Each dot is a clip colored by genre. Genres overlap in every subject.",
       x = "PC1", y = "PC2", color = "Genre") +
  theme_minimal(base_size = 14, base_family = "sans") +
  theme(plot.title = element_text(face = "bold"),
        strip.text = element_text(face = "bold"))
p4
ggsave(file.path("output", "compare_pca_by_genre.png"), p4, width = 14, height = 9, bg = "white")