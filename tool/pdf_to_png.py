"""Renders one PDF page to PNG, to check the Arabic shaping by eye.

Usage: python tool/pdf_to_png.py input.pdf output.png [dpi] [page]
Needs PyMuPDF (pip install pymupdf). pdftoppm does the same job.
"""

import sys

import fitz


def main():
    source, target = sys.argv[1], sys.argv[2]
    dpi = int(sys.argv[3]) if len(sys.argv) > 3 else 150
    number = int(sys.argv[4]) if len(sys.argv) > 4 else 1
    with fitz.open(source) as document:
        document[number - 1].get_pixmap(dpi=dpi).save(target)
        print(f"{target}: page {number} of {document.page_count}")


if __name__ == "__main__":
    main()
