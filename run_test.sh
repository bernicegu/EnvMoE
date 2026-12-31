#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
PYTHON="${PYTHON:-python}"
export OMP_NUM_THREADS="${OMP_NUM_THREADS:-2}"
export MKL_NUM_THREADS="${MKL_NUM_THREADS:-2}"
export OPENBLAS_NUM_THREADS="${OPENBLAS_NUM_THREADS:-2}"
EPOCHS="${EPOCHS:-2}"
OUT_DIR="${OUT_DIR:-test_runs/run_$(date +%Y%m%d_%H%M%S)_$$}"
mkdir -p "$OUT_DIR"
exec > >(tee "$OUT_DIR/run.log") 2>&1
echo "Output: $OUT_DIR"
"$PYTHON" -c 'import torch, numpy, pandas, scipy; print("Torch:",torch.__version__,"CUDA:",torch.cuda.is_available()); print("Device:",torch.cuda.get_device_name(0) if torch.cuda.is_available() else "CPU"); print("numpy:",numpy.__version__,"pandas:",pandas.__version__,"scipy:",scipy.__version__)'
echo "=== 1/5: Cross-validation ==="
"$PYTHON" train_moe_gxe.pyc \
  --snp test_data/train.raw --pheno test_data/phenotype.tsv --env test_data/train_env.tsv \
  --folds 4 --repeats 1 --epochs "$EPOCHS" --hidden_dim 16 --num_experts 4 \
  --max_len 12 --batch_size 32 --num_workers 0 --seed 42 \
  --scenarios CV00,CV0,CV1 --legacy_rng_replay --output_dir "$OUT_DIR/cv"
echo "=== 2/5: Train and save model ==="
"$PYTHON" train_predict_moe_gxe.pyc train \
  --snp test_data/train.raw --pheno test_data/phenotype.tsv --env test_data/train_env.tsv \
  --epochs "$EPOCHS" --hidden_dim 16 --num_experts 4 --max_len 12 \
  --batch_size 32 --num_workers 0 --seed 42 --output_dir "$OUT_DIR/model"
echo "=== 3/5: Predict new materials in new environments ==="
"$PYTHON" train_predict_moe_gxe.pyc predict --model_dir "$OUT_DIR/model" \
  --snp test_data/new_samples.raw --env test_data/new_env.tsv --output_dir "$OUT_DIR/prediction"
echo "=== 4/5: Check reordered SNPs and requested pairs ==="
"$PYTHON" train_predict_moe_gxe.pyc predict --model_dir "$OUT_DIR/model" \
  --snp test_data/new_samples_reordered.raw --env test_data/new_env.tsv --output_dir "$OUT_DIR/prediction_reordered"
"$PYTHON" train_predict_moe_gxe.pyc predict --model_dir "$OUT_DIR/model" \
  --snp test_data/new_samples_reordered.raw --env test_data/new_env.tsv \
  --pairs test_data/prediction_pairs.tsv --output_dir "$OUT_DIR/prediction_pairs"
echo "=== 5/5: Validate output files and row counts ==="
"$PYTHON" verify_results.pyc "$OUT_DIR"
echo "ALL CHECKS PASSED: $OUT_DIR"
