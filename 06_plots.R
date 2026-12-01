# Results plots with ggplot2, for one subject
# Run after 03_model.R and 04_pca.R

library(ggplot2)
library(paletteer)

sub <- "sub-005"   # change this for each subject
set.seed(2026)     # makes the shuffle test repeatable

# --- Load the saved results -------------------------------------------------------
res  <- readRDS(file.path("output", sub, "model_results.rds"))
y    <- res$y                                  # true genre of each clip
pred <- factor(res$pred, levels = levels(y))   # predicted genre of each clip
acc  <- res$accuracy                           # overall accuracy

# =====================================================================================
# Plot 1: Confusion matrix per subject heatmap
# Each row = the genre really playing; each square = % predicted as each genre
# =====================================================================================
conf <- as.data.frame(table(true = y, predicted = pred))
conf$percent <- round(100 * conf$Freq / 48)   # each genre has 48 clips

p1 <- ggplot(conf, aes(x = predicted, y = true, fill = percent)) +
  geom_tile(color = "white") +
  geom_text(aes(label = percent), size = 4) +
  scale_fill_gradientn(colours = c("#FDF6F0", "#F4B6A6", "#eaa1ab", "#da7d7c"),
                      limits = c(0, 100)) +
  labs(title = "Confusion matrix per subject",
       subtitle = paste(sub, "- % of each true genre predicted as each genre"),
       x = "Predicted genre", y = "True genre", fill = "%") +
  theme_minimal(base_size = 14,  base_family = "Sans") +
  theme(plot.title = element_text(face = "bold"),
        axis.text.x = element_text(angle = 45, hjust = 1))
p1
ggsave(file.path("output", sub, "confusion_heatmap.png"), p1, width = 9, height = 7, bg = "white")

# =====================================================================================
# Plot 2: Accuracy for each genre (color gets brighter as accuracy goes up)
# =====================================================================================
genre_acc <- data.frame(genre = levels(y),
                        accuracy = as.vector(tapply(pred == y, y, mean)))

p2 <- ggplot(genre_acc, aes(x = reorder(genre, accuracy), y = accuracy, fill = accuracy)) +
  geom_col() +
  geom_hline(yintercept = 0.10, linetype = "dashed") +
  geom_text(aes(label = paste0(round(100 * accuracy), "%")), hjust = -0.2) +
  scale_fill_distiller(palette = "GnBu", direction = 1,
                     limits = c(0, 1), guide = "none") +
  coord_flip() +
  scale_y_continuous(labels = scales::percent, limits = c(0, 1)) +
  labs(title = "Genre clips predicted correctly by subject",
       subtitle = paste(sub, "best predictions"),
       x = NULL, y = "Accuracy") +
  theme_minimal(base_size = 14,  base_family = "Sans") +
  theme(plot.title = element_text(face = "bold"))

p2
ggsave(file.path("output", sub, "accuracy_by_genre.png"), p2, width = 9, height = 5.5, bg = "white")
