# G×E Expert Model

This project implements a PyTorch-based phenotype prediction model that accounts for genotype-by-environment interactions (G×E).

## 1. Runtime Environment

Use Python 3.10 to run the software.

| Software or Hardware | Version or Model |
| --- | --- |
| Python | 3.10.18 |
| PyTorch | 2.4.1.post300 |
| NumPy | 1.24.4 |
| pandas | 1.5.3 |
| SciPy | 1.15.2 |
| GPU | NVIDIA GeForce RTX 4090 |

Install the dependencies:

```bash
pip install -r requirements.txt
```

## 2. Input Files

### 2.1 Genotype File (genotype.raw)

Use the PLINK additive genotype format, with fields separated by spaces or tabs. The first six columns are FID, IID, PAT, MAT, SEX, and PHENOTYPE.

SNP genotypes begin in the seventh column. SNP column names must be unique, and allele orientation and genotype coding must be consistent. Missing genotypes are encoded as -1.

### 2.2 Phenotype File (phenotype.tsv)

A tab-separated text file containing at least the following three columns:

| Field | Description |
| --- | --- |
| sample | Genotype identifier, corresponding to the IID column in the genotype file |
| env | Environment identifier, corresponding to the env column in the environment file |
| value | Target trait value |

### 2.3 Environment File (environment.tsv)

A tab-separated text file containing the environment identifier (`env`) and date (`YYYYMMDD`).

## 3. Cross-Validation

```bash
python train_moe_gxe.pyc \
  --snp genotype.raw \
  --pheno phenotype.tsv \
  --env environment.tsv \
  --label_col value \
  --folds 5 --repeats 6 --epochs 20 \
  --scenarios CV00,CV0,CV1 \
  --seed 42 --output_dir outputs
```

### 3.1 Default Parameters

| Parameter | Default Value |
| --- | --- |
| Number of cross-validation folds (--folds) | 5 |
| Number of repetitions (--repeats) | 6 |
| Number of training epochs (--epochs) | 20 |
| Batch size (--batch_size) | 32 |
| Learning rate (--lr) | 0.0003 |
| Weight decay (--weight_decay) | 0.00001 |
| Hidden dimension (--hidden_dim) | 128 |
| Number of experts (--num_experts) | 4 |
| Dropout (--dropout) | 0.1 |
| Maximum environmental sequence length (--max_len) | 60 |
| Random seed (--seed) | 42 |
| Optimizer | Adam |
| Loss function | SmoothL1Loss |

### 3.2 Validation Scenarios

| Scenario | Description |
| --- | --- |
| CV00 | Prediction of new genotypes in new environments. The training set excludes both the held-out genotypes and the held-out environments. |
| CV0 | Prediction in new environments. All phenotypic observations from the held-out environments are excluded from training. |
| CV1 | Prediction of new genotypes. All phenotypic observations of the held-out genotypes are excluded from training. |

### 3.3 Output Files

When `--label_col value` is specified, the output directory contains:

| File | Description |
| --- | --- |
| moe_gxe_value_predictions.csv | Observed and predicted phenotypes for each test observation |
| moe_gxe_value_metrics.csv | Pearson correlation coefficient and RMSE for each fold and validation scenario |
| moe_gxe_value_env_metrics.csv | Prediction accuracy based on prediction records pooled by validation scenario and environment |
| moe_gxe_value_split_envs.csv | Training and test environment information for each fold |

## 4. Full-Dataset Model Training and Saving

This standalone training and deployment utility trains the final model using all successfully matched genotype–environment phenotypic observations.

```bash
python train_predict_moe_gxe.pyc train \
  --snp genotype.raw \
  --pheno phenotype.tsv \
  --env environment.tsv \
  --output_dir saved_model
```

Parameters such as `--epochs`, `--hidden_dim`, `--num_experts`, and `--max_len` can be specified as needed.

The model directory contains:

| File | Description |
| --- | --- |
| model.pt | Trained model weights |
| model_config.json | Model architecture, hyperparameters, and feature configuration |
| env_normalizer.npz | Normalization parameters fitted on the training environments |
| snp_markers.tsv | SNP markers used during training and their order |

## 5. Independent Phenotype Prediction

Load the saved model and provide the genotypes of new individuals and the target environmental data:

```bash
python train_predict_moe_gxe.pyc predict \
  --model_dir saved_model \
  --snp new_genotype.raw \
  --env new_environment.tsv \
  --output_dir prediction
```

## 6. Example Test

The distribution includes synthetic datasets and a one-command test script:

```bash
bash run_test.sh
```

To run the test in the background:

```bash
nohup bash run_test.sh > test.log 2>&1 &
```

To increase the number of training epochs:

```bash
EPOCHS=100 bash run_test.sh
```

The synthetic dataset contains 40 training genotypes, 500 SNPs, 8 training environments, and 320 training phenotype records. It also includes 12 new genotypes and 2 new environments.
