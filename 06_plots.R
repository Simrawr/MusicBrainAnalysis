# Results plots with ggplot2, for one subject
# Run after 03_model.R and 04_pca.R

library(ggplot2)

sub <- "sub-001"   # change this for each subject
set.seed(2026)     # makes the shuffle test repeatable

# --- Load the saved results -------------------------------------------------------
res  <- readRDS(file.path("output", sub, "model_results.rds"))
y    <- res$y                                  # true genre of each clip
pred <- factor(res$pred, levels = levels(y))   # predicted genre of each clip
acc  <- res$accuracy                           # overall accuracy

# =====================================================================================
# Plot 1: Shuffle test
# Scramble the genre labels 1000 times to see what accuracy luck alone gives
# =====================================================================================
null_acc <- c()
for (i in 1:1000) {
  null_acc <- c(null_acc, mean(pred == sample(y)))
}
max(null_acc)            # best accuracy from scrambled labels
mean(null_acc >= acc)    # p-value: share of shuffles that did as well as the real model

null_df <- data.frame(accuracy = null_acc)

p1 <- ggplot(null_df, aes(x = accuracy)) +
  geom_histogram(bins = 25, fill = "#9B8FD9", color = "white") +
  geom_vline(xintercept = acc, color = "#FF3B30", linewidth = 1.5) +
  annotate("text", x = acc, y = Inf, vjust = 2, hjust = 1.08, fontface = "bold",
           label = paste0("Real model: ", round(100 * acc, 1), "%")) +
  scale_x_continuous(labels = scales::percent) +
  coord_cartesian(xlim = c(0, 0.4)) +
  labs(title = "Genre can be predicted far better than chance",
       subtitle = paste(sub, "- purple bars: 1,000 models with scrambled genre labels"),
       x = "Accuracy", y = "Number of shuffles") +
  theme_minimal(base_size = 14)
p1
ggsave(file.path("output", sub, "shuffle_test.png"), p1, width = 9, height = 5.5, bg = "white")

# =====================================================================================
# Plot 2: Confusion matrix heatmap
# Each row = the genre really playing; each square = % predicted as each genre
# =====================================================================================
conf <- as.data.frame(table(true = y, predicted = pred))
conf$percent <- round(100 * conf$Freq / 48)   # each genre has 48 clips

p2 <- ggplot(conf, aes(x = predicted, y = true, fill = percent)) +
  geom_tile(color = "white") +
  geom_text(aes(label = percent), size = 4) +
  scale_fill_distiller(palette = "YlOrRd", direction = 1) +
  labs(title = "Which genres the brain separates and confuses",
       subtitle = paste(sub, "- % of each true genre predicted as each genre"),
       x = "Predicted genre", y = "True genre", fill = "%") +
  theme_minimal(base_size = 14) +
  theme(axis.text.x = element_text(angle = 45, hjust = 1))
p2
ggsave(file.path("output", sub, "confusion_heatmap.png"), p2, width = 9, height = 7, bg = "white")

# =====================================================================================
# Plot 3: Accuracy for each genre (color gets brighter as accuracy goes up)
# =====================================================================================
genre_acc <- data.frame(genre = levels(y),
                        accuracy = as.vector(tapply(pred == y, y, mean)))

p3 <- ggplot(genre_acc, aes(x = reorder(genre, accuracy), y = accuracy, fill = accuracy)) +
  geom_col() +
  geom_hline(yintercept = 0.10, linetype = "dashed") +
  geom_text(aes(label = paste0(round(100 * accuracy), "%")), hjust = -0.2) +
  scale_fill_viridis_c(option = "plasma", end = 0.9, guide = "none") +
  coord_flip() +
  scale_y_continuous(labels = scales::percent, limits = c(0, 1)) +
  labs(title = "Classical and hip-hop are the easiest to identify",
       subtitle = paste(sub, "- share of each genre's clips predicted correctly; dashed line = chance (10%)"),
       x = NULL, y = "Accuracy") +
  theme_minimal(base_size = 14)
p3
ggsave(file.path("output", sub, "accuracy_by_genre.png"), p3, width = 9, height = 5.5, bg = "white")

# =====================================================================================
# Plot 4: PCA plot, colored by genre, with each genre's average as a big diamond
# =====================================================================================
pca <- readRDS(file.path("output", sub, "pca_results.rds"))
df <- pca$scores
centers <- aggregate(cbind(PC1, PC2) ~ genre, data = df, FUN = mean)

p4 <- ggplot(df, aes(x = PC1, y = PC2, color = genre)) +
  geom_point(alpha = 0.6) +
  geom_point(data = centers, size = 6, shape = 18) +
  scale_color_brewer(palette = "Paired") +
  labs(title = "Genres overlap on the main patterns of brain activity",
       subtitle = paste(sub, "- each dot is a clip; diamonds are genre averages"),
       x = paste0("PC1 (", round(100 * pca$var_exp[1], 1), "% of variance)"),
       y = paste0("PC2 (", round(100 * pca$var_exp[2], 1), "% of variance)"),
       color = "Genre") +
  theme_minimal(base_size = 14)
p4
ggsave(file.path("output", sub, "pca_ggplot.png"), p4, width = 9, height = 6.5, bg = "white")