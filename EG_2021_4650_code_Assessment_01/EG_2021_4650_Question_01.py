"""Starter scaffold for Assessment 01 - Question 1.

Student: M.R. Miflal Ahamed
Registration: EG/2021/4650
"""

from pathlib import Path

import cv2


ROOT = Path(__file__).resolve().parents[1]
IMAGE_DIR = ROOT / "IPCV_ ASSIGNMENT_01_DATABASE" / "Images_ For_Preliminary_Part"
OUT_DIR = ROOT / "EG_2021_4650_outputs" / "Q01"


def load_source() -> cv2.typing.MatLike:
    image_path = IMAGE_DIR / "Image_1.jpg"
    image = cv2.imread(str(image_path), cv2.IMREAD_GRAYSCALE)
    if image is None:
        raise FileNotFoundError(image_path)
    return image


def save_average_filter_outputs(image: cv2.typing.MatLike) -> None:
    kernel_sizes = [3, 5, 11, 15]
    for kernel_size in kernel_sizes:
        # TODO: replace this placeholder with your own mean-filter implementation.
        filtered = image.copy()
        output_path = OUT_DIR / f"Q1_average_k{kernel_size}.png"
        cv2.imwrite(str(output_path), filtered)


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    image = load_source()
    cv2.imwrite(str(OUT_DIR / "Q1_original.png"), image)
    save_average_filter_outputs(image)
    print("Question 1 starter created outputs. Replace the TODO block with your solution.")


if __name__ == "__main__":
    main()
