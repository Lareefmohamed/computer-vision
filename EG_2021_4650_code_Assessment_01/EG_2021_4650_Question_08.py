"""Starter scaffold for Assessment 01 - Question 8.

Student: M.R. Miflal Ahamed
Registration: EG/2021/4650
"""

from pathlib import Path

import cv2
import numpy as np


ROOT = Path(__file__).resolve().parents[1]
IMAGE_DIR = ROOT / "IPCV_ ASSIGNMENT_01_DATABASE" / "Images_ For_Preliminary_Part"
OUT_DIR = ROOT / "EG_2021_4650_outputs" / "Q08"


def load_ct_image() -> cv2.typing.MatLike:
    image_path = IMAGE_DIR / "Image_4.jpg"
    image = cv2.imread(str(image_path), cv2.IMREAD_COLOR)
    if image is None:
        raise FileNotFoundError(image_path)
    return image


def segment_organs(ct_image: cv2.typing.MatLike) -> cv2.typing.MatLike:
    gray = cv2.cvtColor(ct_image, cv2.COLOR_BGR2GRAY)
    _ = gray
    # TODO: build and refine the organ mask.
    return np.zeros_like(gray)


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    ct_image = load_ct_image()
    mask = segment_organs(ct_image)
    overlay = ct_image.copy()
    overlay[mask > 0] = (0, 0, 255)
    cv2.imwrite(str(OUT_DIR / "Q8_mask.png"), mask)
    cv2.imwrite(str(OUT_DIR / "Q8_overlay.png"), overlay)
    print("Question 8 starter prepared. Replace the placeholder mask with your segmentation pipeline.")


if __name__ == "__main__":
    main()
