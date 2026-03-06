"""Starter scaffold for Assessment 01 - Question 10.

Student: M.R. Miflal Ahamed
Registration: EG/2021/4650
"""

from pathlib import Path
import csv

import cv2
import numpy as np


ROOT = Path(__file__).resolve().parents[1]
IMAGE_DIR = ROOT / "IPCV_ ASSIGNMENT_01_DATABASE" / "Images_ For_Preliminary_Part"
OUT_DIR = ROOT / "EG_2021_4650_outputs" / "Q10"


def load_image() -> cv2.typing.MatLike:
    image_path = IMAGE_DIR / "Image_6.jpg"
    image = cv2.imread(str(image_path), cv2.IMREAD_GRAYSCALE)
    if image is None:
        raise FileNotFoundError(image_path)
    return image


def area_and_perimeter(mask: cv2.typing.MatLike) -> tuple[int, float]:
    area = int(np.count_nonzero(mask))
    contours, _ = cv2.findContours(mask, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)
    perimeter = float(sum(cv2.arcLength(contour, True) for contour in contours))
    return area, perimeter


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    image = load_image()

    # TODO: create a binary image and apply erosion, dilation, opening, and closing.
    binary = image.copy()
    erosion = image.copy()
    dilation = image.copy()
    opening = image.copy()
    closing = image.copy()

    outputs = {
        "binary": binary,
        "erosion": erosion,
        "dilation": dilation,
        "opening": opening,
        "closing": closing,
    }

    rows: list[list[object]] = [["operation", "area_pixels", "perimeter_pixels"]]
    for name, result in outputs.items():
        cv2.imwrite(str(OUT_DIR / f"Q10_{name}.png"), result)
        area, perimeter = area_and_perimeter(result)
        rows.append([name, area, f"{perimeter:.2f}"])

    with (OUT_DIR / "Q10_metrics.csv").open("w", newline="", encoding="utf-8") as handle:
        csv.writer(handle).writerows(rows)

    print("Question 10 starter prepared. Replace the placeholder images with your morphology pipeline.")


if __name__ == "__main__":
    main()
