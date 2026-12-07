# WSL Ubuntu ML environment

This project sets up a general-purpose Python environment for x86-64 Ubuntu on WSL2. It uses Python 3.12.16, uv 0.13.9, and PyTorch 2.9.1 with CUDA 12.8. The environment includes Hugging Face libraries, PEFT, common numerical and data science libraries, and JupyterLab by default. Projects that need extra dependencies can use their own environments.

## Installation

1. Run `nvidia-smi` in Ubuntu. If the command is missing from your PATH, try `/usr/lib/wsl/lib/nvidia-smi`. Install the NVIDIA driver on Windows so WSL can access the GPU. The PyTorch CUDA wheel includes the runtime dependencies.
2. Clone this repository into your Ubuntu filesystem and run setup.

   ```bash
   mkdir -p ~/projects
   git clone https://github.com/abucus/ml-env-setup.git ~/projects/ml-env-setup
   cd ~/projects/ml-env-setup
   bash setup.sh
   ```

   If `curl` is missing, run `sudo apt update && sudo apt install curl` first.

Setup reuses the pinned version of uv if it is available or downloads it into `.tools`. uv manages Python and installs the locked dependencies into the project's `.venv`. The setup script then runs a forward and backward pass on the GPU with a small, randomly initialized BERT model and LoRA. The check runs entirely on locally generated data. Run `bash setup.sh check` to repeat it. Allow about 10 GB of free disk space for the CUDA wheels, extraction, and caches during the first install.

## Daily use

When you open the project in VS Code through Remote SSH, select `.venv/bin/python` in the project directory as the Python interpreter. From an Ubuntu shell, run the following from the project directory.

```bash
source .venv/bin/activate
jupyter lab --no-browser
```

Keep the environment and active code on the Ubuntu filesystem. You can store archived data on a mounted drive such as `/mnt/d`. Set `UV_CACHE_DIR` or `HF_HOME` before running the relevant command to change its cache location. uv can use hard links when its cache and `.venv` are on the same filesystem.

## AutoGluon Tabular

For tabular baselines, run `bash autogluon/setup.sh` from the repository root. It installs AutoGluon Tabular with CatBoost and LightGBM into `autogluon/.venv` using its own lockfile. It also registers the **AutoGluon Tabular** Jupyter kernel for your user.

Start JupyterLab as usual from your project directory and select **AutoGluon Tabular** for the notebook. For scripts, use `autogluon/.venv/bin/python` from this repository or activate that environment first. To update its dependencies, run `bash autogluon/setup.sh lock`, then `bash autogluon/setup.sh`.

## Updating and reproducing the environment

| File | Purpose |
| --- | --- |
| `pyproject.toml` | Direct dependencies, dependency groups, CUDA wheel source, and pinned uv version |
| `.python-version` | Exact Python version |
| `uv.lock` | Resolved versions, download sources, and hashes for direct and transitive dependencies |
| `setup.sh` | Installs the environment, updates the lockfile, and runs GPU verification |
| `verify.py` | Runs a forward and backward pass with locally generated data |

The installer uses `uv sync --locked`. Run `bash setup.sh` from the same Git revision on another x86-64 WSL Ubuntu system to recreate the environment with the same Python version and dependency lockfile. The host manages the Windows driver and WSL version.

After changing direct dependencies, update the lockfile and reinstall.

```bash
bash setup.sh lock
bash setup.sh
```

To upgrade one package, run `bash setup.sh lock --upgrade-package PACKAGE_NAME`. To omit the notebook tools from the default install, set `default-groups = []` in `pyproject.toml`, update the lockfile, and rerun setup. Commit configuration and lockfile changes together. Manage models, data, and project-specific dependencies as needed.

[uv locking and syncing](https://docs.astral.sh/uv/concepts/projects/sync/) | [PyTorch CUDA releases](https://pytorch.org/get-started/previous-versions/) | [NVIDIA CUDA on WSL guide](https://docs.nvidia.com/cuda/wsl-user-guide/index.html)
