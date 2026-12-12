#!/usr/bin/env Rscript
#------------------------------------------------#
#            Randomly select samples             # 
#               from populations                 #
#------------------------------------------------#

# Input files and variables
# -------------------------------------------------------------------------------------------------- #
# POPFILE - Path to a TSV file containing the list of sample names and the corresponding populations (header required: sample_name, population)
  # Samples are listed one per line, fields are tab separated: sample name, a string defining the population (e.g. pop1)
# OUTFOLDER - Path to output folder
# SEED - Set random seed
# N - number of iterations
# n - number of  samples to be randomly drawn

POPFILE="ENTER_PATH_AND_FILE_NAME_OF_POP_TSV_FILE"
OUTFOLDER="ENTER_OUTPUT_DIRECTORY_PATH"
SEED=12345
n=3
N=100
# -------------------------------------------------------------------------------------------------- #

set.seed(SEED)

# Create output directory if it does not exist
dir.create(OUTFOLDER, showWarnings = FALSE, recursive = TRUE)

# Read original population file
pops <- read.table(POPFILE,  header = TRUE,  sep = "\t",  stringsAsFactors = FALSE)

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
  outfile <- file.path(OUTFOLDER, sprintf("rarefaction_%03d.tsv", iter))
  
   # Write output file
  write.table(rarefied, file = outfile, sep = "\t", quote = FALSE, row.names = FALSE, col.names = TRUE)
}
