"""Starter scaffold for Assessment 01 - Question 6.

Student: M.R. Miflal Ahamed
Registration: EG/2021/4650
"""

from pathlib import Path

import cv2
import numpy as np
import pywt


ROOT = Path(__file__).resolve().parents[1]
IMAGE_DIR = ROOT / "IPCV_ ASSIGNMENT_01_DATABASE" / "Images_ For_Preliminary_Part"
OUT_DIR = ROOT / "EG_2021_4650_outputs" / "Q06"


def load_image() -> cv2.typing.MatLike:
    image_path = IMAGE_DIR / "Image_3.jpg"
    image = cv2.imread(str(image_path), cv2.IMREAD_GRAYSCALE)
    if image is None:
        raise FileNotFoundError(image_path)
    return image


def build_modified_image(image: cv2.typing.MatLike) -> cv2.typing.MatLike:
    # TODO: form I' according to the exact expression in the assignment.
    return image.copy()


def wavelet_smooth(image: cv2.typing.MatLike) -> cv2.typing.MatLike:
    coeffs = pywt.dwt2(image.astype(np.float32), "haar")
    ll, (lh, hl, hh) = coeffs
    # TODO: decide which detail bands to suppress before reconstruction.
    reconstructed = pywt.idwt2((ll, (lh, hl, hh)), "haar")
    return np.clip(reconstructed, 0, 255).astype(np.uint8)


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    image = load_image()
    modified = build_modified_image(image)
    reconstructed = wavelet_smooth(modified)
    cv2.imwrite(str(OUT_DIR / "Q6_original.png"), image)
    cv2.imwrite(str(OUT_DIR / "Q6_modified.png"), modified)
    cv2.imwrite(str(OUT_DIR / "Q6_reconstructed.png"), reconstructed)
    print("Question 6 starter prepared. Fill in the image-formation step and wavelet editing choices.")


if __name__ == "__main__":
    main()
