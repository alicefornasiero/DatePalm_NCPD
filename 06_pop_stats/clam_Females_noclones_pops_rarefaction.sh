#!/bin/bash
#SBATCH --nodes=1
#SBATCH --cpus-per-task=16
#SBATCH --partition=batch
#SBATCH -J clam
#SBATCH -o /ibex/project/c2042/celiim/DatePalm_population_genetics/06_analysis/Females/logs/clam.%J.out
#SBATCH -e /ibex/project/c2042/celiim/DatePalm_population_genetics/06_analysis/Females/logs/clam.%J.err
#SBATCH --mail-user=alice.fornasiero@kaust.edu.sa
#SBATCH --mail-type=ALL
#SBATCH --time=01:00:00
#SBATCH --mem=30G

# indir - Input folder
# min_prop - Fraction of samples that must pass thresholds (0.0-1.0)
# min_dp - Minimum depth required. Sites below this are not callable.
# max_dp - Maximum depth allowed. Sites above this are not callable (often repetitive regions).
# min_mean_dp - Minimum mean depth across samples.
# max_mean_dp - Maximum mean depth across samples.
# min_gq - Minimum gq to count depth (GVCF input only)
# chr_file - List of the chromosomes to include in the analysis.
# pop_file - Path to samples TSV file (with header). Columns: sample_name, population.

indir=/ibex/scratch/projects/c2042/celiim/DatePalm_population_genetics/06_analysis/Females/snp_pruning
# min_prop=0.9
min_dp=7
max_dp=50
min_gq=30
min_mean_dp=5
max_mean_dp=50
win_size=100000
threads=$SLURM_CPUS_PER_TASK
pop_file=/ibex/project/c2042/celiim/DatePalm_population_genetics/06_analysis/Females/sNMF/noclones/Female_populations_pop.tsv
vcf_file=/ibex/scratch/projects/c2042/celiim/DatePalm_population_genetics/06_analysis/Females/snp_pruning/Females_noclones_noprivall_renamed_clam.vcf.gz

# Activate conda environment
source ~/miniconda3/bin/activate
conda activate clam_v1.1.4

# Change to working directory
cd $indir
OUTDIR=${indir}/pops
mkdir -p ${OUTDIR}

# Generate the array of slurms
files=( $(dirname ${pop_file})/rarefaction/*.tsv )
CURRENT_ITER=${files[${SLURM_ARRAY_TASK_ID}]}
N_ITER=$(basename ${CURRENT_ITER} .tsv)

#####
# 1 # Run clam loci and stat on samples divided into populations
#####

# Run clam loci to calculate callable sites from depth statistics on samples divided in populations (admixed individuals removed)
clam loci \
--output Females_noclones_noadmix_pops_call_${N_ITER}.zarr \
--min-depth ${min_dp} \
--max-depth ${max_dp} \
--min-mean-depth ${min_mean_dp} \
--max-mean-depth ${max_mean_dp} \
--min-gq ${min_gq} \
--exclude Chr14_male.SDR,ChrC,ChrM \
--threads ${threads} \
/ibex/scratch/projects/c2042/celiim/DatePalm_population_genetics/04_snp_call/Females/Females_noclones_depth.zarr \
--samples ${CURRENT_ITER}

# Calculate population genetic statistics from the samples divided in populations (admixed individuals were removed)
clam stat \
--callable Females_noclones_noadmix_pops_call_${N_ITER}.zarr \
--window-size ${win_size} \
--exclude Chr14_male.SDR,ChrC,ChrM \
--force-samples \
--threads ${threads} \
--outdir ${OUTDIR}/${N_ITER} \
${vcf_file}

# sort output files
tail -n+2 ${OUTDIR}/${N_ITER}/heterozygosity.tsv | sort -V > ${OUTDIR}/${N_ITER}/heterozygosity_sorted.tsv
tail -n+2 ${OUTDIR}/${N_ITER}/pi.tsv | sort -V > ${OUTDIR}/${N_ITER}/pi_sorted.tsv
rm ${OUTDIR}/${N_ITER}/fst.tsv
rm ${OUTDIR}/${N_ITER}/dxy.tsv
