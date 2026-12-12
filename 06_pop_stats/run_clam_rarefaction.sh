#!/bin/bash
#SBATCH --nodes=1
#SBATCH --cpus-per-task=16
#SBATCH --partition=batch
#SBATCH -J clam
#SBATCH -o clam.%J.out
#SBATCH -e clam.%J.err
#SBATCH --time=01:00:00
#SBATCH --mem=30G
#SBATCH --array=0-99

# Run clam software as an aray to calculate heterozigosity and pi in each sample using gVCF files as input

# ----------------------------------------------------------------------- #
# PROJECT_FOLDER - Path to project folder where depth.zarr archive is stored
# OUTPREFIX - prefix for the output .zarr archive containing the callable sites
# INPREFIX - prefix for the input .zarr archive containing depth info
# MIN_DP - Minimum depth required at the sample level. Sites below this are not callable.
# MAX_DP - Maximum depth allowed at the sample level. Sites above this are not callable (often repetitive regions).
# MIN_MEAN_DP - Minimum mean depth across samples (it is not a cumulative value)
# MAX_MEAN_DP - Maximum mean depth across samples (it is not a cumulative value)
# MIN_GQ - Minimum genotype quality to count depth (for GVCF input only)
# CHR_TO_EXCLUDE - Path to text file with comma-seaparated list of chromosomes to be excluded
# WIN_SIZE - Size of the window in bp
# POP_FILE - Path to a TSV file containing the list of sample names and the corresponding populations (header required: sample_name, population)
  # Samples are listed one per line, fields are tab separated: sample name, a string defining the population (e.g. pop1)
# VCF_FILE - Path to to input multi-sample vcf file with filtered snps used in the calculation of pop stats

PROJECT_FOLDER="ENTER_INPUT_DIRECTORY_PATH"
OUTPREFIX="ENTER_OUTPUT_PREFIX_NAME_OF_ZARR_ARCHIVE"
INPREFIX="ENTER_INPUT_PREFIX_NAME_OF_ZARR_ARCHIVE"
MIN_DP="ENTER_MIN_READ_DEPTH_PER_SAMPLE"
MAX_DP="ENTER_MAX_READ_DEPTH_PER_SAMPLE"
MIN_MEAN_DP="ENTER_MIN_MEAN_READ_DEPTH"
MAX_MEAN_DP="ENTER_MAX_MEAN_READ_DEPTH"
MIN_GQ="ENTER_MIN_GENOTYPE_QUALITY"
CHR_TO_EXCLUDE="ENTER_FILE_PATH"
WIN_SIZE="ENTER_WINDOW_SIZE"
POP_FILE="ENTER_PATH_AND_FILE_NAME_OF_POP_FILE"
VCF_FILE="ENTER_PATH_AND_FILE_NAME_OF_INPUT_VCF_FILE"
THREADS=$SLURM_CPUS_PER_TASK

# Activate conda environment
source ~/miniconda3/bin/activate
conda activate clam_v1.1.4

# Change to working directory
cd $PROJECT_FOLDER
OUTDIR=${PROJECT_FOLDER}/pops
mkdir -p ${OUTDIR}

# Generate the array of slurms
files=( $(dirname ${POP_FILE})/rarefaction/*.tsv )
CURRENT_ITER=${files[${SLURM_ARRAY_TASK_ID}]}
N_ITER=$(basename ${CURRENT_ITER} .tsv)

#####
# 1 # Run clam loci and stat on samples divided into populations
#####

# Run clam loci to calculate callable sites from depth statistics on samples divided in populations (admixed individuals removed)
clam loci \
--output ${OUTPREFIX}_callable_${N_ITER}.zarr \
--min-depth ${MIN_DP} \
--max-depth ${MAX_DP} \
--min-mean-depth ${MIN_MEAN_DP} \
--max-mean-depth ${MAX_MEAN_DP} \
--min-gq ${MIN_GQ} \
--exclude-file ${CHR_TO_EXCLUDE} \
--THREADS ${THREADS} \
${INPREFIX}_depth.zarr \
--samples ${CURRENT_ITER}

# Calculate population genetic statistics from the samples divided in populations (admixed individuals were removed)
clam stat \
--callable ${OUTPREFIX}_callable_${N_ITER}.zarr \
--window-size ${WIN_SIZE} \
--exclude-file ${CHR_TO_EXCLUDE} \
--force-samples \
--THREADS ${THREADS} \
--outdir ${OUTDIR}/${N_ITER} \
${VCF_FILE}
