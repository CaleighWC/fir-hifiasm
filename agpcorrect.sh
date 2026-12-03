#!/bin/bash

# Instructions to create python virtualenv before running this script:

#module load StdEnv/2026
#module load python/3.15.2
#virtualenv --no-download agpcorrect_env
#source agpcorrect_env/bin/activate
#pip install --no-index --upgrade pip
#pip install biopython

# Create variables with paths and names of input files
printf "\nSaving variables\n"

# Input fasta 
fasta_path="/scratch/cwcharle/fir-hifiasm/agpcorrect/Dec_1_2026"
fasta_name="concat.fa.gz"

# AGP from PretextView
agp_path="${fasta_path}"
agp_name="highRes_tracks2.pretext.agp_1"

# Output path
out_path="${fasta_path}"

# Enter virtual environment
printf "\nEntering virtual environment\n"
source agpcorrect_env/bin/activate

# Run AGPCorrect
printf "\nRunning AGPCorrect\n"

./PretextMap/AGPCorrect \
${fasta_path}/${fasta_name} \
${agp_path}/${agp_name} \
>${out_path}/corrected.agp

# Run pretext-to-asm
python ./agp-tpf-utils/src/tola/assembly/scripts/pretext_to_asm.py \
--assembly ${fasta_path}/${fasta_name} \
--pretext ${out_path}/corrected.agp \
--write-log \
--output ${out_path}/corrected.fa

# Leave virtual environment
deactivate

