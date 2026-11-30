# Compare the elastic-net accuracy across subjects
# Run this after 03_model.R has been run for each subject.
 
subjects <- c("sub-001", "sub-002", "sub-003", "sub-004", "sub-005")
 
# --- Collect each subject's accuracy -----------------------------------------------
accuracy <- c()
for (s in subjects) {
  res <- readRDS(file.path("output", s, "model_results.rds"))
  accuracy <- c(accuracy, res$accuracy)
}
 
results <- data.frame(subject = subjects, accuracy = round(accuracy, 3))
results
mean(accuracy)          # average accuracy across subjects
 
# --- Bar chart with the 10% chance line --------------------------------------------
png(file.path("output", "accuracy_by_subject.png"), width = 700, height = 500)
barplot(results$accuracy, names.arg = results$subject, ylim = c(0, 1),
        col = "steelblue", ylab = "Accuracy",
        main = "Genre decoding accuracy by subject")
abline(h = 0.10, lty = 2)   # chance: 1 out of 10 genres
dev.off()
 
write.csv(results, file.path("output", "accuracy_by_subject.csv"), row.names = FALSE)