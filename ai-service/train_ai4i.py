from __future__ import annotations

import argparse
import json
import math
import random
import zipfile
from pathlib import Path
from urllib.request import urlretrieve

import numpy as np
import pandas as pd
import torch
from sklearn.metrics import f1_score, precision_score, recall_score
from sklearn.model_selection import train_test_split
from sklearn.preprocessing import StandardScaler
from torch import nn
from torch.utils.data import DataLoader, TensorDataset


ROOT = Path(__file__).resolve().parent
DATA_DIR = ROOT / "data"
MODEL_DIR = ROOT / "models"
UCI_ZIP_URL = (
    "https://archive.ics.uci.edu/static/public/601/"
    "ai4i+2020+predictive+maintenance+dataset.zip"
)
LABEL_COLUMNS = ["TWF", "HDF", "PWF", "OSF", "RNF"]
NUMERIC_COLUMNS = [
    "Air temperature [K]",
    "Process temperature [K]",
    "Rotational speed [rpm]",
    "Torque [Nm]",
    "Tool wear [min]",
]
TYPE_COLUMNS = ["Type_H", "Type_L", "Type_M"]


class FailureNet(nn.Module):
    def __init__(self, input_size: int, output_size: int) -> None:
        super().__init__()
        self.net = nn.Sequential(
            nn.Linear(input_size, 32),
            nn.ReLU(),
            nn.Dropout(0.08),
            nn.Linear(32, 32),
            nn.ReLU(),
            nn.Linear(32, output_size),
        )

    def forward(self, x: torch.Tensor) -> torch.Tensor:
        return self.net(x)


def set_seed(seed: int) -> None:
    random.seed(seed)
    np.random.seed(seed)
    torch.manual_seed(seed)
    if torch.cuda.is_available():
        torch.cuda.manual_seed_all(seed)


def ensure_dataset() -> Path:
    DATA_DIR.mkdir(parents=True, exist_ok=True)
    csv_candidates = list(DATA_DIR.rglob("*.csv"))
    if csv_candidates:
        return csv_candidates[0]

    zip_path = DATA_DIR / "ai4i.zip"
    print(f"Downloading AI4I dataset from {UCI_ZIP_URL}")
    urlretrieve(UCI_ZIP_URL, zip_path)

    with zipfile.ZipFile(zip_path) as archive:
        archive.extractall(DATA_DIR)

    csv_candidates = list(DATA_DIR.rglob("*.csv"))
    if not csv_candidates:
        raise FileNotFoundError("AI4I CSV could not be found after extraction.")

    return csv_candidates[0]


def build_features(frame: pd.DataFrame) -> tuple[np.ndarray, np.ndarray, dict]:
    typed = pd.get_dummies(frame["Type"], prefix="Type")
    for column in TYPE_COLUMNS:
        if column not in typed.columns:
            typed[column] = 0
    typed = typed[TYPE_COLUMNS]

    numeric = frame[NUMERIC_COLUMNS].astype("float32")
    scaler = StandardScaler()
    scaled_numeric = scaler.fit_transform(numeric).astype("float32")
    features = np.concatenate([scaled_numeric, typed.to_numpy(dtype="float32")], axis=1)
    labels = frame[LABEL_COLUMNS].astype("float32").to_numpy()

    metadata = {
        "numeric_columns": NUMERIC_COLUMNS,
        "type_columns": TYPE_COLUMNS,
        "label_columns": LABEL_COLUMNS,
        "scaler_mean": scaler.mean_.tolist(),
        "scaler_scale": scaler.scale_.tolist(),
        "dataset": "AI4I 2020 Predictive Maintenance",
        "dataset_source": UCI_ZIP_URL,
    }
    return features, labels, metadata


def train(args: argparse.Namespace) -> None:
    set_seed(args.seed)
    csv_path = ensure_dataset()
    frame = pd.read_csv(csv_path)
    features, labels, metadata = build_features(frame)

    x_train, x_test, y_train, y_test = train_test_split(
        features,
        labels,
        test_size=0.2,
        random_state=args.seed,
        stratify=frame["Machine failure"],
    )

    device = torch.device("cuda" if torch.cuda.is_available() and not args.cpu else "cpu")
    print(f"Training device: {device}")

    train_ds = TensorDataset(torch.tensor(x_train), torch.tensor(y_train))
    train_loader = DataLoader(train_ds, batch_size=args.batch_size, shuffle=True)
    model = FailureNet(features.shape[1], labels.shape[1]).to(device)

    positive_counts = torch.tensor(y_train.sum(axis=0), dtype=torch.float32)
    negative_counts = torch.tensor(y_train.shape[0] - y_train.sum(axis=0), dtype=torch.float32)
    pos_weight = torch.clamp(negative_counts / torch.clamp(positive_counts, min=1), max=80).to(device)
    criterion = nn.BCEWithLogitsLoss(pos_weight=pos_weight)
    optimizer = torch.optim.AdamW(model.parameters(), lr=args.learning_rate, weight_decay=0.001)

    for epoch in range(1, args.epochs + 1):
        model.train()
        total_loss = 0.0
        for xb, yb in train_loader:
            xb = xb.to(device)
            yb = yb.to(device)
            optimizer.zero_grad(set_to_none=True)
            loss = criterion(model(xb), yb)
            loss.backward()
            optimizer.step()
            total_loss += loss.item() * xb.size(0)

        if epoch == 1 or epoch % 10 == 0 or epoch == args.epochs:
            avg_loss = total_loss / len(train_ds)
            print(f"epoch={epoch:03d} loss={avg_loss:.5f}")

    model.eval()
    with torch.no_grad():
        logits = model(torch.tensor(x_test).to(device)).cpu()
        probabilities = torch.sigmoid(logits).numpy()

    predictions = (probabilities >= args.threshold).astype("int32")
    metrics = {
        "device": str(device),
        "torch_version": torch.__version__,
        "rows": int(len(frame)),
        "threshold": args.threshold,
        "micro_f1": float(f1_score(y_test, predictions, average="micro", zero_division=0)),
        "macro_f1": float(f1_score(y_test, predictions, average="macro", zero_division=0)),
        "micro_precision": float(precision_score(y_test, predictions, average="micro", zero_division=0)),
        "micro_recall": float(recall_score(y_test, predictions, average="micro", zero_division=0)),
    }

    MODEL_DIR.mkdir(parents=True, exist_ok=True)
    torch.save(
        {
            "state_dict": model.cpu().state_dict(),
            "input_size": features.shape[1],
            "output_size": labels.shape[1],
        },
        MODEL_DIR / "ai4i_failure_model.pt",
    )
    (MODEL_DIR / "metadata.json").write_text(
        json.dumps(metadata, indent=2),
        encoding="utf-8",
    )
    (MODEL_DIR / "metrics.json").write_text(
        json.dumps(metrics, indent=2),
        encoding="utf-8",
    )

    print(json.dumps(metrics, indent=2))


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser()
    parser.add_argument("--epochs", type=int, default=80)
    parser.add_argument("--batch-size", type=int, default=256)
    parser.add_argument("--learning-rate", type=float, default=0.001)
    parser.add_argument("--threshold", type=float, default=0.45)
    parser.add_argument("--seed", type=int, default=42)
    parser.add_argument("--cpu", action="store_true")
    return parser.parse_args()


if __name__ == "__main__":
    train(parse_args())
