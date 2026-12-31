#!/usr/bin/env bash
set -euo pipefail
shopt -s nullglob

PYTHON_BIN="${PYTHON_BIN:-python}"
ENV_FILE="${ENV_FILE:-./all_env.xls}"
SCRIPT="${SCRIPT:-./train_moe_gxe.pyc}"
PHE_DIR="${PHE_DIR:-./phe}"
SNP_DIR="${SNP_DIR:-./snp}"
OUTPUT_ROOT="${OUTPUT_ROOT:-./outputs_moe_adj_replay}"
FOLDS="${FOLDS:-5}"
REPEATS="${REPEATS:-6}"
EPOCHS="${EPOCHS:-20}"
BATCH_SIZE="${BATCH_SIZE:-32}"
SEED="${SEED:-42}"

for f in "$SCRIPT" "$ENV_FILE"; do
  [[ -f "$f" ]] || { echo "ERROR: missing file: $f" >&2; exit 1; }
done
for d in "$PHE_DIR" "$SNP_DIR"; do
  [[ -d "$d" ]] || { echo "ERROR: missing directory: $d" >&2; exit 1; }
done
phe_files=("$PHE_DIR"/*_phe.txt)
(("${#phe_files[@]}" > 0)) || { echo "ERROR: no *_phe.txt files in $PHE_DIR" >&2; exit 1; }
mkdir -p "$OUTPUT_ROOT"
for phe_file in "${phe_files[@]}"; do
  trait="$(basename "$phe_file" _phe.txt)"
  snp_file="$SNP_DIR/${trait}_vcf_plink.genotype.txt"
  out_dir="$OUTPUT_ROOT/$trait"
  [[ -f "$snp_file" ]] || { echo "WARN: skip $trait, missing SNP: $snp_file" >&2; continue; }
  mkdir -p "$out_dir"
  "$PYTHON_BIN" -u "$SCRIPT" \
    --snp "$snp_file" \
    --pheno "$phe_file" \
    --env "$ENV_FILE" \
    --phe_name "$trait" \
    --label_col adj_pheno \
    --folds "$FOLDS" \
    --repeats "$REPEATS" \
    --epochs "$EPOCHS" \
    --batch_size "$BATCH_SIZE" \
    --seed "$SEED" \
    --scenarios CV00,CV0,CV1 \
    --legacy_rng_replay \
    --output_dir "$out_dir" 2>&1 | tee "$out_dir/${trait}_moe_adj.log"
  echo "DONE: $trait"
done
echo "All available traits finished. Output root: $OUTPUT_ROOT"
