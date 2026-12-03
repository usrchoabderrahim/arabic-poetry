"""Joins the demo frames and the exported page into docs/demo.mp4 and .gif.

    flutter test tool/screenshots_test.dart
    python tool/make_demo.py

Needs ffmpeg on PATH.
"""
import pathlib
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
FRAMES = ROOT / 'build' / 'demo_frames'
PAGE = ROOT / 'docs' / 'sample_output_page1.png'
PAPER = '0xF3F7FC'
WIDTH, HEIGHT = 720, 1560


def ffmpeg(*args):
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', *args], check=True)


def main():
    listing = FRAMES / 'frames.txt'
    if not listing.exists():
        sys.exit('Run: flutter test tool/screenshots_test.dart')

    # The last scene is the PDF page that the app's PdfService wrote.
    end = FRAMES / 'pdf_page.png'
    ffmpeg('-i', str(PAGE), '-vf',
           f'scale={WIDTH - 40}:-2:flags=lanczos,'
           f'pad={WIDTH}:{HEIGHT}:(ow-iw)/2:(oh-ih)/2:color={PAPER}',
           '-frames:v', '1', str(end))

    lines = []
    for row in listing.read_text().split('\n'):
        if row:
            name, seconds = row.split()
            lines += [f"file '{name}'", f'duration {seconds}']
    lines += [f"file '{end.name}'", 'duration 3.5', f"file '{end.name}'"]
    concat = FRAMES / 'concat.txt'
    concat.write_text('\n'.join(lines) + '\n')

    video = ROOT / 'docs' / 'demo.mp4'
    ffmpeg('-f', 'concat', '-safe', '0', '-i', str(concat),
           '-vf', 'fps=30,format=yuv420p', '-c:v', 'libx264', '-crf', '24',
           '-movflags', '+faststart', str(video))

    gif = ROOT / 'docs' / 'demo.gif'
    ffmpeg('-i', str(video), '-vf',
           'fps=10,scale=360:-2:flags=lanczos,split[a][b];'
           '[a]palettegen=max_colors=96:stats_mode=diff[p];'
           '[b][p]paletteuse=dither=bayer:bayer_scale=4:diff_mode=rectangle',
           str(gif))
    for path in (video, gif):
        print(f'{path.relative_to(ROOT)}  {path.stat().st_size / 1e6:.2f} MB')


if __name__ == '__main__':
    main()
