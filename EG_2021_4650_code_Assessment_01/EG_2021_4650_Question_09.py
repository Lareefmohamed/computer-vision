"""Starter scaffold for Assessment 01 - Question 9.

Student: M.R. Miflal Ahamed
Registration: EG/2021/4650
"""

from pathlib import Path

import cv2


ROOT = Path(__file__).resolve().parents[1]
IMAGE_DIR = ROOT / "IPCV_ ASSIGNMENT_01_DATABASE" / "Images_ For_Preliminary_Part"
OUT_DIR = ROOT / "EG_2021_4650_outputs" / "Q09"


def load_mri() -> cv2.typing.MatLike:
    image_path = IMAGE_DIR / "Image_5.jpg"
    image = cv2.imread(str(image_path), cv2.IMREAD_GRAYSCALE)
    if image is None:
        raise FileNotFoundError(image_path)
    return image


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    image = load_mri()

    # TODO: replace these placeholders with the enhancement methods required by the assignment.
    histogram_equalized = image.copy()
    contrast_stretched = image.copy()
    denoised = image.copy()

    cv2.imwrite(str(OUT_DIR / "Q9_original.png"), image)
    cv2.imwrite(str(OUT_DIR / "Q9_histogram_equalized.png"), histogram_equalized)
    cv2.imwrite(str(OUT_DIR / "Q9_contrast_stretched.png"), contrast_stretched)
    cv2.imwrite(str(OUT_DIR / "Q9_denoised.png"), denoised)
    print("Question 9 starter prepared. Implement the three enhancement branches before using the report template.")


if __name__ == "__main__":
    main()
