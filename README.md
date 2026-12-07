# WSL Ubuntu 通用 ML 环境

这套配置给 Windows PC 上的 WSL2 Ubuntu（x86-64）建立一个通用 Python 环境。它使用 Python 3.12.16、uv 0.13.9 和 PyTorch 2.9.1 CUDA 12.8。Core 包含 Hugging Face 生态、PEFT、常见数值和数据科学库，以及默认启用的 JupyterLab。需要额外依赖的项目可以在自己的目录建环境。

## 安装

1. 在 Ubuntu 里运行 `nvidia-smi`。如果命令不在 PATH，可运行 `/usr/lib/wsl/lib/nvidia-smi`。GPU 驱动装在 Windows，WSL 通过 Windows 驱动访问显卡。PyTorch 的 CUDA wheel 已含运行时依赖。
2. 假设压缩包下载到 Windows 的 Downloads，在 Ubuntu 里运行：

   ```bash
   mkdir -p ~/projects
   tar -xzf /mnt/c/Users/tengm/Downloads/wsl-ml-core.tar.gz -C ~/projects
   cd ~/projects/wsl-ml-core
   bash setup.sh
   ```

   如果 `curl` 缺失，先运行 `sudo apt update && sudo apt install curl`。

安装会复用对应版本的 uv，或在项目内的 `.tools` 下载它。uv 管理 Python，在项目下同步 `.venv`，然后用一个随机初始化的小型 BERT + LoRA 在 GPU 上跑前向和反向。检查无须下载模型或数据。以后可用 `bash setup.sh check` 复查。首次安装留出约 10 GB 可用空间，给 CUDA wheel、解包和缓存留余量。

## 日常使用

在通过 VS Code Remote SSH 打开的 Ubuntu 窗口里，把 Python 解释器选为 `~/projects/wsl-ml-core/.venv/bin/python`。从 Ubuntu shell 启用环境：

```bash
source ~/projects/wsl-ml-core/.venv/bin/activate
jupyter lab --no-browser
```

环境和活跃代码适合放在 Ubuntu 的 Linux 文件系统内。归档数据可以放在机械盘的 `/mnt/d`。如果希望改变缓存位置，可在启动相应命令前设置 `UV_CACHE_DIR` 或 `HF_HOME`。uv 缓存和 `.venv` 在同一个文件系统时可以共享硬链接。

## 修改和复现

| 文件 | 用途 |
| --- | --- |
| `pyproject.toml` | 直接依赖、可选分组、CUDA wheel 来源、uv 版本 |
| `.python-version` | Python 精确版本 |
| `uv.lock` | 直接和传递依赖的已解析版本、下载来源和哈希 |
| `setup.sh` | 安装、更新锁文件和运行 GPU 验证 |
| `verify.py` | 本地生成数据执行前向和反向的环境检查 |

默认安装使用 `uv sync --locked`。在另一套同架构的 WSL Ubuntu 解压同一份配置并再次运行 `bash setup.sh`，就会按相同的 Python 版本和依赖锁文件重建。Windows 驱动和 WSL 版本仍由主机管理。

修改直接依赖后，显式重建锁文件再安装：

```bash
bash setup.sh lock
bash setup.sh
```

更新单个包可以用 `bash setup.sh lock --upgrade-package 包名`。暂时不需要 JupyterLab 时，可把 `pyproject.toml` 中的 `default-groups` 改成 `[]`，然后更新锁文件并重跑安装。建议把配置和锁文件一同提交到 Git。模型、数据和各项目特有的依赖按需管理。

[uv 的锁文件和同步](https://docs.astral.sh/uv/concepts/projects/sync/) · [PyTorch CUDA 发行版本](https://pytorch.org/get-started/previous-versions/) · [NVIDIA CUDA on WSL 指南](https://docs.nvidia.com/cuda/wsl-user-guide/index.html)
