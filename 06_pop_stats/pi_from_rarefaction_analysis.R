#!/usr/bin/env Rscript

# ============================================================
# Genome-wide nucleotide diversity from rarefaction analysis
# ============================================================
# Directory containing the 100 rarefaction folders:
# rarefaction_001, rarefaction_002, ..., rarefaction_100
pi_dir <- "/ibex/project/c2042/celiim/DatePalm_population_genetics/06_analysis/Females/snp_pruning/pops"
# Population order in figures and tables
population_order <- c("pop1", "pop2", "pop3", "pop4")


# Load libraries
library(ggplot2)
library(dplyr)

# Move to input directory
setwd(pi_dir)

# ==============================
# 1. IDENTIFY ALL RAREFACTION FILES
# ==============================

# List all directories whose names match the pattern:
# rarefaction_ followed by one or more digits
paths <- list.files(
  path = pi_dir,
  pattern = "^rarefaction_[0-9]+$",
  full.names = TRUE
)

# Construct individual pi.tsv file paths
files <- file.path(paths, "pi.tsv")

# Extract rarefaction iteration from directory path
iteration_id <- basename(paths)
iteration_id <- sub("rarefaction_",  "", iteration_id)

# Remove the "rarefaction_" prefix and convert the remaining number into an integer.
iteration_number <- as.integer(sub("rarefaction_", "", iteration_id))

# =================================================
# 2. READ EACH pi.tsv FILE AND CALCULATE GENOME-WIDE PI
# =================================================

# lapply() applies the same set of operations to every pi.tsv file
# seq_along(files) generates the indices 1, 2, ..., 100
# The results from each iteration will be stored in a list
results <- lapply(seq_along(files), function(i) {
    # Select the file corresponding to the current iteration
    f <- files[i]
    cat("Reading:", iteration_id[i], "\n")
   # Read the pi.tsv file as a tab-separated table
    x <- read.table(f, header = TRUE, sep = "\t", stringsAsFactors = FALSE, check.names = FALSE)
    # Define the columns required for calculating genome-wide pi
    required_columns <- c("population","comparisons","differences")

    # Keep windows with valid pairwise comparisons
    x <- x[x$comparisons > 0, ]

    # Calculate genome-wide pi separately for each population
    populations <- split(x, x$population)

  # ----------------------------------------------------------
  # 2A. CALCULATE GENOME-WIDE PI FOR EACH POPULATION
  # ----------------------------------------------------------
    # Repeat the calculation separately for each population.
    genomewide <- lapply(population_order, function(pop) {
        
        # Select only the rows belonging to the current population.
        # Each row represents a genomic window.
        dat <- populations[[pop]]
        # Check that the current population is present in the file.
        if (is.null(dat) || nrow(dat) == 0) {
          stop("No valid windows for ", pop, " in ", f)
        }
        # Sum the number of pairwise comparisons across all windows.
        # This gives the total number of comparisons contributing to the genome-wide estimate.
        total_comparisons <- sum(dat$comparisons)
        # Sum the number of pairwise nucleotide differences across all windows.
        total_differences <- sum(dat$differences)
 
        # Create a data frame containing the genome-wide estimate for the current population and rarefaction iteration.
        # Genome-wide pi is calculated as:  pi = sum(differences across windows) / sum(comparisons across windows)
        # This is a weighted estimate across windows, rather than the unweighted average of window-specific pi values.
        data.frame(
            iteration = iteration_id[i],
            iteration_number = iteration_number[i],
            population = pop,
            genomewide_pi = total_differences / total_comparisons,
            total_comparisons = total_comparisons,
            total_differences = total_differences,
            n_windows = nrow(dat))
  })
  # Combine the four population-specific data frames into a single data frame for the current rarefaction iteration.
  do.call(rbind, genomewide)
})

# ============================================================
# 3. COMBINE RESULTS FROM ALL RAREFACTION ITERATIONS
# ============================================================

# Combine the results from all 100 iterations into one data frame.
# The resulting table contains 400 rows: 100 iterations x 4 populations.
replicate_pi <- do.call(rbind, results)
# Convert population into a factor and explicitly define its order for subsequent tables and plots.
replicate_pi$population <- factor(replicate_pi$population, levels = population_order)
# Sort the results first by population and then by iteration.
replicate_pi <- replicate_pi[order(replicate_pi$population, replicate_pi$iteration_number) , ]
# Save all genome-wide estimates
write.table(replicate_pi, file = file.path(pi_dir, "genomewide_pi_all_iterations.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)

# ----------------------------
# 4. SUMMARY STATISTICS
# ----------------------------
# Calculate summary statistics separately for each population.
summary_pi <- do.call(rbind, lapply(population_order, function(pop) {
    # Extract the 100 genome-wide pi estimates for the current population, one estimate per rarefaction iteration.
    dat <- replicate_pi$genomewide_pi[replicate_pi$population == pop]
    # Calculate descriptive statistics and empirical 95% rarefaction intervals.
    data.frame(population = pop,
      n_iterations = length(dat),
      mean_pi = mean(dat),
      median_pi = median(dat),
      sd_pi = sd(dat),
      min_pi = min(dat),
      max_pi = max(dat),
      lower_95 = unname(quantile(dat, 0.025)),
      upper_95 = unname(quantile(dat, 0.975)))
  })
)

cat("\nGenome-wide nucleotide diversity summary:\n")
print(summary_pi, digits = 8)

# This file contains the individual rarefaction estimates used to calculate the summary statistics.
write.table(replicate_pi, file = file.path(outdir, "genomewide_pi_all_iterations.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)

# Export the summary statistics for each population. This file contains the mean, median, standard deviation, and empirical 95% rarefaction interval.
write.table(summary_pi, file = file.path(outdir, "genomewide_pi_summary.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)

# ============================================================
# 5. GENERATE BOXPLOT OF GENOME-WIDE PI ESTIMATES
# ============================================================

# Create a boxplot showing the distribution of genome-wide
# pi estimates obtained across the 100 rarefaction iterations.
p1 <- ggplot( replicate_pi, aes(x = population, y = genomewide_pi)) +
              # outlier.shape = NA hides the default outlier points because all individual estimates will be displayed separately below.
              geom_boxplot(width = 0.55, outlier.shape = NA, fill = "grey85", color = "black") +
              # Add individual points representing the genome-wide pi estimate from each rarefaction iteration.
              # jitter spreads overlapping points horizontally to make the distribution easier to visualize.             
              geom_jitter(width = 0.12, height = 0, size = 2, alpha = 0.65) +
              labs(title = "Rarefaction to 3 individuals per population", x = "", y = expression("Genome-wide " * pi * "")) +
              theme_classic(base_size = 14) +
              theme(plot.title = element_text(face = "bold", hjust = 0.5),
                axis.title = element_text(face = "bold"))

ggsave(file.path(pi_dir, "genomewide_pi_rarefaction_boxplot.png"), plot = p1, width = 7, height = 5, dpi = 300)
ggsave(file.path(pi_dir, "genomewide_pi_rarefaction_boxplot.pdf"),  plot = p1,  width = 7, height = 5)

# ============================================================
# 6. GENERATE PLOT OF MEDIAN PI AND 95% RAREFACTION INTERVALS
# ============================================================

# Create a plot showing the median genome-wide pi estimate for each population, together with its empirical 95% rarefaction interval.
p2 <- ggplot(summary_pi,  aes(x = population, y = median_pi)) +
              # Draw vertical error bars representing the lower and upper limits of the empirical 95% rarefaction interval.
              geom_errorbar(aes(ymin = lower_95, ymax = upper_95), width = 0.15, linewidth = 0.8) +
              # Add a point representing the median genome-wide pi estimate.
              geom_point(size = 3) +
              labs(title = "Median and empirical 95% rarefaction intervals", x = "", y = expression("Genome-wide " * pi * "")) +
              theme_classic(base_size = 14) +
              theme(plot.title = element_text(face = "bold", hjust = 0.5),
                axis.title = element_text(face = "bold"))

ggsave(file.path(pi_dir, "genomewide_pi_rarefaction_intervals.png"), plot = p2, width = 7, height = 5, dpi = 300)
ggsave(file.path(pi_dir, "genomewide_pi_rarefaction_intervals.pdf"), plot = p2, width = 7, height = 5)



wide <- replicate_pi %>%
  select(iteration_number, population, genomewide_pi) %>%
  pivot_wider(
    names_from = population,
    values_from = genomewide_pi
  )
