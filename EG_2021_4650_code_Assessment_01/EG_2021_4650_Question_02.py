"""Starter scaffold for Assessment 01 - Question 2.

Student: M.R. Miflal Ahamed
Registration: EG/2021/4650
"""

from pathlib import Path
import csv

import cv2
import numpy as np


ROOT = Path(__file__).resolve().parents[1]
IMAGE_DIR = ROOT / "IPCV_ ASSIGNMENT_01_DATABASE" / "Images_ For_Preliminary_Part"
OUT_DIR = ROOT / "EG_2021_4650_outputs" / "Q02"


def load_image() -> cv2.typing.MatLike:
    image_path = IMAGE_DIR / "Image_2.jpg"
    image = cv2.imread(str(image_path), cv2.IMREAD_GRAYSCALE)
    if image is None:
        raise FileNotFoundError(image_path)
    return image


def add_salt_and_pepper(image: cv2.typing.MatLike, amount: float, seed: int) -> cv2.typing.MatLike:
    noisy = image.copy()
    rng = np.random.default_rng(seed)
    # TODO: select pixels and inject salt-and-pepper noise.
    return noisy


def run_experiment(image: cv2.typing.MatLike) -> list[list[object]]:
    rows: list[list[object]] = [["noise_percent", "kernel_size", "metric"]]
    for noise_percent in (10, 20):
        noisy = add_salt_and_pepper(image, noise_percent / 100.0, 4650 + noise_percent)
        cv2.imwrite(str(OUT_DIR / f"Q2_noisy_{noise_percent}pct.png"), noisy)
        for kernel_size in (3, 5, 11):
            # TODO: apply median filtering and compute a metric such as PSNR.
            denoised = noisy.copy()
            cv2.imwrite(str(OUT_DIR / f"Q2_median_{noise_percent}pct_k{kernel_size}.png"), denoised)
            rows.append([noise_percent, kernel_size, "TODO"])
    return rows


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    image = load_image()
    rows = run_experiment(image)
    with (OUT_DIR / "Q2_metrics.csv").open("w", newline="", encoding="utf-8") as handle:
        csv.writer(handle).writerows(rows)
    print("Question 2 starter prepared. Fill in the noise model, filtering, and metric calculation.")


if __name__ == "__main__":
    main()
