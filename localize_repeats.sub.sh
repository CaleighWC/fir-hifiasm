#!/bin/bash

#SBATCH --time=0-06:00:00
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=28
#SBATCH --mem=128G
#SBATCH --job-name="localize_repeats.sub.sh"
#SBATCH --account=def-dirwin
#SBATCH --output=job_%j.out
#SBATCH --mail-user=cwc@zoology.ubc.ca
#SBATCH --mail-type=ALL

# Setting initial variables

scratchpath="/home/cwcharle/scratch"

this_filename="localize_repeats.sub.sh"

prologue_filename="tools/single_job_prologue.sh"

# Run prologue script to take care of some logging and synchronize jobtimes
source ${prologue_filename}

# Load modules
printf "\nCurrently loaded modules\n"
module list

module load \
bwa/0.7.18 \
samblaster/0.1.26 \
samtools/1.22.1

printf "\nCurrently loaded modules\n"
module list

# Create variables with paths and names of input and output files
# This is the last spot where you need to ADD VARIABLES (3/3)

## Paths to important directories

# The project directory
projdir="/project/6006056/cwcharle/fir-hifiasm/"

# The scratch directory for hifiasm project results
assemblyscratch="/scratch/cwcharle/fir-hifiasm/"

# The path where you would like the job output to be placed
out_dir_path="${assemblyscratch}/localize_repeats"
log_archive_dir="${projdir}/copied_output_logs/localize_repeats"

# The path to the fasta file with repeat sequences

rep_path="/scratch/cwcharle/finding-centromere-repeats/blast+/2026-Sep-09_09-59-10"

rep_name="top_clusters_global.fa"

# The path to the reference fasta
ref_path="/scratch/cwcharle/fir-hifiasm/agpcorrect/Dec_1_2026"
ref_name="corrected.1.primary.fa.gz"

# The path to and names of the Hi-C Reads
hic_R1_path="/home/cwcharle/project/gw2022_data/HiC_raw_reads"
hic_R1_name="P_trochiloides.HiC.R1.fq.gz"

hic_R2_path=${hic_R1_path}
hic_R2_name="P_trochiloides.HiC.R2.fq.gz"

# Path to HiC utils
utils_path="/project/6006056/cwcharle/fir-hifiasm/HapHiC/utils"

# Path to locally installed gfatools
gfatoolspath="${projdir}/gfatools/"

# Copy input files to temp node local directory
# This makes reads/writes faster during the job

cp ${rep_path}/${rep_name} ${SLURM_TMPDIR}

cp ${ref_path}/${ref_name} ${SLURM_TMPDIR}

cp ${hic_R1_path}/${hic_R1_name} ${SLURM_TMPDIR}
cp ${hic_R2_path}/${hic_R2_name} ${SLURM_TMPDIR}

printf "\nThe files in SLURM_TMPDIR are:\n"
echo $(ls ${SLURM_TMPDIR})

# Change working directory to the temp node local directory
# This is just so we can use smaller file paths and all outputs
# are generated on the node

mkdir ${SLURM_TMPDIR}/${jobtime}

printf "\nChanging working directory to job directory within SLURM_TMPDIR\n"
cd ${SLURM_TMPDIR}/${jobtime}

# Run bwa

printf "\nIndexing the fastas with bwa index\n"

bwa index ../${ref_name}
bwa index ../${rep_name}

printf "\nThe files in SLURM_TMPDIR are:\n"
echo $(ls ${SLURM_TMPDIR})

printf "\nRunning bwa-mem to find Hi-C reads matching repeats\n"

printf "\nRunning bwa-mem on R1\n"
bwa mem \
-t 28 \
-5 \
../${rep_name} \
../${hic_R1_name} \
| samtools view \
| grep -v -e 'XA:Z' -e 'SA:Z' |
cut -f1 |
sort -u \
> ./R1_reps_unique.txt

printf "\nbwa-mem on R1 complete\n"

printf "\nRunning bwa-mem on R2\n"
bwa mem \
-t 28 \
-5 \
../${rep_name} \
../${hic_R2_name} \
| samtools view \
| grep -v -e 'XA:Z' -e 'SA:Z' |
cut -f1 |
sort -u \
> ./R2_reps_unique.txt

printf "\nbwa-mem on R2 complete\n"

printf "\nExtracting mates of Hi-C reads matching repeats\n"

seqkit grep -f \
R1_reps_unique.txt \
../${hic_R2_name} \
-o R2_reps_mates.fq.gz

seqkit grep -f \
R2_reps_unique.txt \
../${hic_R1_name} \
-o R1_reps_mates.fq.gz

printf "\nAligning mates of Hi-C reads that match repeats to reference\n"
bwa mem \
-t 28 \
../${ref_name} \
R2_reps_mates.fq.gz \
| samtools view \
-q 30 \
-F 2308 \
-b
> ./R2_vs_ref.bam

bwa mem \
-t 28 \
../${ref_name} \
R1_reps_mates.fq.gz \
| samtools view \
-q 30 \
-F 2308 \
-b
> ./R1_vs_ref.bam

printf "\nMerge resulting bam files\n"
samtools merge \
-@ 28 \
-o combined_vs_ref.bam \
R1_vs_ref.bam \
R2_vs_ref.bam

# Move output back to output directory in projects directory

printf "\nCopying final output file back to projects directory in ${out_dir_path}\n"

mkdir -p ${out_dir_path}/

mkdir -p ${log_archive_dir}/

cp -r ${SLURM_TMPDIR}/${jobtime} ${out_dir_path}/

printf "\n These are the files in the output directory\n"
ls ${out_dir_path}

printf "\n Moving logfile to the output folder \n"
mv ${init_wd}/${log_filename} ${out_dir_path}/${jobtime}

printf "\n Copying logfile to the archive folder \n"
cp ${out_dir_path}/${jobtime}/${log_filename} ${log_archive_dir}

printf "\nScript complete\n"
