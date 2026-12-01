
# MusicBrainAnalysis
STAT 204 Final Project: Simrah Khan & Hafsah Mahmood

**Research question:** Can music genre be identified from patterns of brain activity, and how strongly does genre shape the brain's response compared with other sources of variation?

**Data:** Music Genre fMRI Dataset (OpenNeuro [ds003720](https://openneuro.org/datasets/ds003720); Nakai, Koide-Majima & Nishimoto, 2021). Five participants listened to 15-second clips from 10 genres in an MRI scanner. We use the 12 training runs for each subject: 480 clips per subject, 48 per genre.

**Approach:** For each subject we (1) fit a multinomial elastic-net model that predicts genre from brain activity, and (2) run PCA to check whether genre is a main source of variation. Then we compare the five subjects.

---

## Quick start (for reviewers)

The saved results for all five subjects are already in `output/`, so the summary and plots can be reproduced in under a minute without the brain data.

1. **Open the project.** Open `MusicBrainAnalysis.Rproj` in RStudio. This sets the working directory to this folder; every path in the code is relative to it, and no script uses `setwd()`.
2. **Install packages** (once):
   ```r
   install.packages(c("ggplot2", "glmnet"))
   ```
3. **Restart R** (Session > Restart R) to start from a clean session.
4. **Run `05_compare.R`.** This is the main file. It reads the saved results for all five subjects and reproduces the cross-subject table (`output/summary_by_subject.csv`) and the four comparison plots used in the talk.
5. **Optional: run `06_plots.R`** for the per-subject confusion heatmap and accuracy-by-genre plot. Set the subject on line 7 (`sub <- "sub-001"`, etc.).

### Re-fitting the models from the raw data (optional, slow)
The brain data isn't in the repo (too large), so re-fitting means rebuilding it. For one subject, set `sub` at the top of each script and run them in order:

1. **`00_download.R`**: raw scans from OpenNeuro (~6.2 GB, up to 1 hour). If it times out, delete any partial `.nii` file and re-run.
2. **`01_events.R`**: cleans the clip schedule (should report 480 clips, 48 per genre).
3. **`02_preprocess.R`**: builds `data/processed/features_sub-00X.rds` (needs several GB of memory).
4. **`03_model.R`** and **`04_pca.R`**: fit the models; results go to `output/sub-00X/`.

`00_download.R`, `01_events.R` and `02_preprocess.R` built the processed data from ~31 GB of raw scans. Reviewers do **not** need to run them.

---

## Repository map

```
MusicBrainAnalysis/
├── README.md                     this file
├── MusicBrainAnalysis.Rproj      open this first (sets the working directory)
├── sessionInfo.txt               R and package versions used for the results
├── .gitignore                    keeps data/ out of GitHub
├── clip_data.csv                 [describe what this file is, or remove it]
│
├── 00_download.R                 1. download raw scans for one subject
├── 01_events.R                   2. clean the clip schedule
├── 02_preprocess.R               3. raw scans -> clips x voxels table
├── 03_model.R                    4. elastic-net model (predict genre)
├── 04_pca.R                      5. PCA + ANOVA
├── 05_compare.R                  6. MAIN FILE: compare all subjects
├── 06_plots.R                    7. per-subject result plots
│
├── data/                         NOT in the repo (created by 00-02, ~6 GB per subject)
│   ├── raw/
│   │   └── sub-00X/func/         36 files per subject, from 00_download.R:
│   │       ├── sub-00X_task-Training_run-01_bold.nii      4D brain scan (~514 MB)
│   │       ├── sub-00X_task-Training_run-01_bold.json     scanner settings
│   │       ├── sub-00X_task-Training_run-01_events.tsv    which clip played when
│   │       └── ... same 3 files for runs 02-12
│   └── processed/
│       ├── events_sub-00X.rds    cleaned schedule, 480 clips (from 01_events.R)
│       └── features_sub-00X.rds  480 clips x voxels table + genre, run, brain mask
│                                 (from 02_preprocess.R; input to 03 and 04)
│
└── output/                       IN the repo: all saved results
    ├── summary_by_subject.csv    one row per subject (from 05_compare.R)
    ├── compare_accuracy.png      ┐
    ├── compare_genres.png        │ cross-subject plots (from 05_compare.R)
    ├── compare_pca.png           │
    ├── compare_pca_by_genre.png  ┘
    └── sub-001/ ... sub-005/     one folder per subject:
        ├── model_results.rds     fitted model, accuracy, predictions (03_model.R)
        ├── pca_results.rds       variance explained, PC scores, R² (04_pca.R)
        ├── cv_curve.png          ┐ from 03_model.R
        ├── weights_slice.png     ┘
        ├── pca_scree.png         ┐
        ├── pca_by_genre.png      │ from 04_pca.R
        ├── pca_by_run.png        ┘
        ├── confusion_heatmap.png ┐ from 06_plots.R
        └── accuracy_by_genre.png ┘
```

`sub-00X` stands for each of `sub-001` to `sub-005`.

## Files

| File | What it does | Needs |
|---|---|---|
| `00_download.R` | Downloads one subject's 12 training runs from OpenNeuro (~6 GB) | Internet |
| `01_events.R` | Cleans genre labels; drops the repeated first clip of each run (480 clips left) | Raw data |
| `02_preprocess.R` | Turns 4D brain scans into a clips × voxels table | Raw data |
| `03_model.R` | Elastic-net model predicting genre; accuracy, confusion matrix, significance tests | `data/processed/` |
| `04_pca.R` | PCA; whether genre or run explains the main patterns; ANOVA | `data/processed/` |
| **`05_compare.R`** | **Main file.** Combines all subjects into a summary table and comparison plots | `output/` (included) |
| `06_plots.R` | Per-subject confusion heatmap and accuracy by genre | `output/` (included) |
| `output/sub-00X/` | Saved results (`model_results.rds`, `pca_results.rds`) and plots for each subject | |

---

## Reproducibility

- **Seeds:** `set.seed(2026)` before cross-validation (`03_model.R` line 13) and before the shuffle test (`03_model.R` line 57). PCA is not random; `04_pca.R` sets a seed anyway (line 5).
- **Paths:** relative to the project folder; no `setwd()`.
- **Packages and versions:** see `sessionInfo.txt` (output of `sessionInfo()` from the machine that produced the results).

---

## Plots

All plots are saved as PNG files in `output/`.

**Comparing subjects** (`output/`, made by `05_compare.R`)

| File | What it shows | Code |
|---|---|---|
| `compare_accuracy.png` | Decoding accuracy for each subject with 95% confidence intervals and the 10% chance line | lines 63–77 |
| `compare_genres.png` | Heatmap of accuracy for each genre (columns) in each subject (rows) | lines 87–98 |
| `compare_pca.png` | Share of PC1 explained by genre (R²) for each subject | lines 103–115 |
| `compare_pca_by_genre.png` | PC1 vs PC2 for every subject (one panel each), colored by genre | lines 120–145 |

**For each subject** (`output/sub-00X/`)

| File | What it shows | Code |
|---|---|---|
| `cv_curve.png` | Cross-validation error vs. penalty strength (model diagnostic) | `03_model.R` lines 19–21 |
| `weights_slice.png` | Brain slice showing where the model's most useful voxels are | `03_model.R` lines 42–46 |
| `pca_scree.png` | Variance explained by the first 20 principal components | `04_pca.R` lines 28–32 |
| `pca_by_genre.png` | PC1 vs PC2, colored by genre | `04_pca.R` lines 40–45 |
| `pca_by_run.png` | PC1 vs PC2, colored by run (checks for session effects) | `04_pca.R` lines 48–53 |
| `confusion_heatmap.png` | Percentage of each true genre predicted as each genre | `06_plots.R` lines 20–35 |
| `accuracy_by_genre.png` | Share of each genre's clips predicted correctly, with the 10% chance line | `06_plots.R` lines 40–58 |

---

## Diagnostics

**Elastic net (`03_model.R`)**
- Cross-validation curve: error vs. penalty strength, showing under- and over-fitting (lines 19–21; `output/sub-00X/cv_curve.png`).
- Accuracy on each held-out run, to check no single session drives the result (lines 32–34).
- Confusion matrix from held-out predictions (lines 28–29).
- Exact binomial test against 10% chance (line 54) and a 1,000-shuffle permutation test (lines 57–63).

**PCA (`04_pca.R`)**
- Scree plot (lines 28–32; `pca_scree.png`).
- PC1 vs PC2 colored by run, to check for session effects (lines 48–53; `pca_by_run.png`).
- Check of PC1 against clip timing within a run (lines 71–74) and which runs produce extreme scores (line 76).

---

## Packages

| Package | Used for | Citation |
|---|---|---|
| glmnet | Elastic-net multinomial regression | Friedman, Hastie & Tibshirani (2010). *Journal of Statistical Software*, 33(1), 1–22. |
| ggplot2 | Plots in `05_compare.R` and `06_plots.R` | Wickham (2016). *ggplot2: Elegant Graphics for Data Analysis.* Springer. |
| stats (base R) | `prcomp()`, `lm()`, `anova()`, `binom.test()` | R Core Team (2025). *R: A Language and Environment for Statistical Computing.* |
| RNifti, readr, dplyr, purrr | Preprocessing only (`01_events.R`, `02_preprocess.R`) | See `citation("<package>")` |

**Data citation:** Nakai, T., Koide-Majima, N., & Nishimoto, S. (2021). Music Genre fMRI Dataset. OpenNeuro. doi:10.18112/openneuro.ds003720












