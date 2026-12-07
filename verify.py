"""Smoke-test the installed environment with in-memory data."""

import argparse
import platform
from pathlib import Path

import torch
from datasets import Dataset
from peft import LoraConfig, get_peft_model
from transformers import BertConfig, BertForSequenceClassification


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--require-cuda", action="store_true")
    args = parser.parse_args()

    expected_python = Path(".python-version").read_text().strip()
    actual_python = platform.python_version()
    if actual_python != expected_python:
        raise SystemExit(f"Expected Python {expected_python}, got {actual_python}")
    if torch.version.cuda is None:
        raise SystemExit("Expected a CUDA-enabled PyTorch build.")

    has_cuda = torch.cuda.is_available()
    print(f"Python {actual_python}, PyTorch {torch.__version__}, CUDA build {torch.version.cuda}")
    if args.require_cuda and not has_cuda:
        raise SystemExit(
            "PyTorch cannot access an NVIDIA GPU. In WSL run nvidia-smi "
            "(or /usr/lib/wsl/lib/nvidia-smi); on Windows check the NVIDIA driver "
            "and run wsl -l -v to confirm the distro uses WSL2."
        )

    device = torch.device("cuda" if has_cuda else "cpu")
    if has_cuda:
        print(f"GPU: {torch.cuda.get_device_name(device)}")
    else:
        print("Running the ML smoke test on CPU.")

    data = Dataset.from_dict({"input_ids": [[1, 2, 3], [3, 2, 1]], "labels": [0, 1]})
    batch = data.with_format("torch")[:]
    model = BertForSequenceClassification(
        BertConfig(
            vocab_size=16,
            hidden_size=16,
            num_hidden_layers=1,
            num_attention_heads=2,
            intermediate_size=32,
            num_labels=2,
        )
    )
    model = get_peft_model(
        model, LoraConfig(task_type="SEQ_CLS", r=2, target_modules=["query", "value"])
    ).to(device)
    loss = model(**{name: tensor.to(device) for name, tensor in batch.items()}).loss
    loss.backward()
    if not torch.isfinite(loss).item():
        raise SystemExit("The model produced a non-finite loss.")
    print(f"BERT + LoRA forward and backward passed on {device}.")


if __name__ == "__main__":
    main()
