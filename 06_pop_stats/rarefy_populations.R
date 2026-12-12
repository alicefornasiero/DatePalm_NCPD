pop_file <- "/ibex/project/c2042/celiim/DatePalm_population_genetics/06_analysis/Females/sNMF/noclones/Female_populations_pop.tsv"
n <- 3
N <- 100
outdir <- "/ibex/project/c2042/celiim/DatePalm_population_genetics/06_analysis/Females/sNMF/noclones/rarefaction"
seed <- 12345

set.seed(seed)

# Create output directory if it does not exist
dir.create(outdir, showWarnings = FALSE, recursive = TRUE)

# Read original population file
pops <- read.table(pop_file,  header = TRUE,  sep = "\t",  stringsAsFactors = FALSE)

# Check population sizes
pop_sizes <- table(pops$population)
print(pop_sizes)

if (any(pop_sizes < n)) {
  stop("At least one population has fewer than n individuals!")
}

# Generate rarefaction files (random sampling of n individuals per population with no replacement within population)
for (iter in seq_len(N)) {

  rarefied <- do.call(
    rbind,
    lapply(split(pops, pops$population), function(pop) {
      pop[sample(seq_len(nrow(pop)), size = n, replace = FALSE), ]
    })
  )

  # Create output file name
  outfile <- file.path(outdir, sprintf("rarefaction_%03d.tsv", iter))
  
   # Write output file
  write.table(rarefied, file = outfile, sep = "\t", quote = FALSE, row.names = FALSE, col.names = TRUE)
}
