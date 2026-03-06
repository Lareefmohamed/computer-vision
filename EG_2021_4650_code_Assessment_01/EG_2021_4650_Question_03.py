"""Starter scaffold for Assessment 01 - Question 3.

Student: M.R. Miflal Ahamed
Registration: EG/2021/4650
"""

from pathlib import Path

import cv2


ROOT = Path(__file__).resolve().parents[1]
IMAGE_DIR = ROOT / "IPCV_ ASSIGNMENT_01_DATABASE" / "Images_ For_Preliminary_Part"
OUT_DIR = ROOT / "EG_2021_4650_outputs" / "Q03"


def load_image() -> cv2.typing.MatLike:
    image_path = IMAGE_DIR / "Image_3.jpg"
    image = cv2.imread(str(image_path), cv2.IMREAD_GRAYSCALE)
    if image is None:
        raise FileNotFoundError(image_path)
    return image


def save_kernel_sweep(image: cv2.typing.MatLike) -> None:
    for kernel_size in (3, 5, 11, 15):
        sigma = max(0.8, kernel_size / 6.0)
        # TODO: use cv2.GaussianBlur or your own Gaussian kernel here.
        filtered = image.copy()
        cv2.imwrite(str(OUT_DIR / f"Q3_gaussian_k{kernel_size}_sigma{sigma:.1f}.png"), filtered)


def save_sigma_sweep(image: cv2.typing.MatLike) -> None:
    for sigma in (0.8, 1.6, 3.0):
        # TODO: keep the kernel fixed and vary sigma.
        filtered = image.copy()
        cv2.imwrite(str(OUT_DIR / f"Q3_sigma_variation_sigma{sigma:.1f}.png"), filtered)


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    image = load_image()
    cv2.imwrite(str(OUT_DIR / "Q3_original.png"), image)
    save_kernel_sweep(image)
    save_sigma_sweep(image)
    print("Question 3 starter prepared. Replace the placeholder saves with your Gaussian filtering workflow.")


if __name__ == "__main__":
    main()
