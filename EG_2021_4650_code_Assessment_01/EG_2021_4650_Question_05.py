"""Starter scaffold for Assessment 01 - Question 5.

Student: M.R. Miflal Ahamed
Registration: EG/2021/4650
"""

from pathlib import Path

import cv2
import numpy as np


ROOT = Path(__file__).resolve().parents[1]
IMAGE_DIR = ROOT / "IPCV_ ASSIGNMENT_01_DATABASE" / "Images_ For_Preliminary_Part"
OUT_DIR = ROOT / "EG_2021_4650_outputs" / "Q05"


def load_image(name: str) -> cv2.typing.MatLike:
    image_path = IMAGE_DIR / name
    image = cv2.imread(str(image_path), cv2.IMREAD_GRAYSCALE)
    if image is None:
        raise FileNotFoundError(image_path)
    return image


def compare_versions(reference: cv2.typing.MatLike, candidate: cv2.typing.MatLike) -> tuple[cv2.typing.MatLike, float, int]:
    diff = cv2.absdiff(reference, candidate)
    return diff, float(np.mean(diff)), int(np.max(diff))


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    image_1 = load_image("Image_1.jpg")
    image_2 = load_image("Image_2.jpg")
    image_3 = load_image("Image_3.jpg")

    # TODO: implement the "self-developed" and built-in versions you want to compare.
    diff_1, mean_1, max_1 = compare_versions(image_1, image_1)
    cv2.imwrite(str(OUT_DIR / "Q5_difference_case1.png"), diff_1)

    with (OUT_DIR / "Q5_summary.txt").open("w", encoding="utf-8") as handle:
        handle.write(f"Case 1 mean difference: {mean_1:.4f}\n")
        handle.write(f"Case 1 max difference: {max_1}\n")
        handle.write("Add the remaining cases after you implement both pipelines.\n")

    _ = image_2, image_3
    print("Question 5 starter prepared. Finish the paired implementations before writing the report discussion.")


if __name__ == "__main__":
    main()
