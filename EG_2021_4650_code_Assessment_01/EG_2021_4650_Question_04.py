"""Starter scaffold for Assessment 01 - Question 4.

Student: M.R. Miflal Ahamed
Registration: EG/2021/4650
"""

from pathlib import Path

import cv2


ROOT = Path(__file__).resolve().parents[1]
IMAGE_DIR = ROOT / "IPCV_ ASSIGNMENT_01_DATABASE" / "Images_ For_Preliminary_Part"
OUT_DIR = ROOT / "EG_2021_4650_outputs" / "Q04"


def load_image() -> cv2.typing.MatLike:
    image_path = IMAGE_DIR / "Image_3.jpg"
    image = cv2.imread(str(image_path), cv2.IMREAD_GRAYSCALE)
    if image is None:
        raise FileNotFoundError(image_path)
    return image


def build_pyramids(image: cv2.typing.MatLike) -> None:
    # TODO: construct Gaussian levels and corresponding Laplacian levels.
    cv2.imwrite(str(OUT_DIR / "Q4_gaussian_level0.png"), image)
    cv2.imwrite(str(OUT_DIR / "Q4_laplacian_level0.png"), image)


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    image = load_image()
    build_pyramids(image)
    print("Question 4 starter prepared. Add your Gaussian/Laplacian pyramid generation code.")


if __name__ == "__main__":
    main()
