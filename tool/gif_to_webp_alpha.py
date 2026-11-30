"""Convertit un GIF (fond blanc) en WebP animé à fond transparent.

Usage : python3 tool/gif_to_webp_alpha.py SOURCE.gif SORTIE.webp [--tolerance 40]

Le fond blanc est retiré par remplissage depuis les quatre coins : les zones
blanches fermées par le contour noir des personnages sont conservées.
"""
import argparse

from PIL import Image, ImageDraw, ImageSequence

WHITE_TOLERANCE = 40


def clear_background(frame: Image.Image, tolerance: int) -> Image.Image:
    rgba = frame.convert('RGBA')
    w, h = rgba.size
    for xy in ((0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1)):
        ImageDraw.floodfill(rgba, xy, (0, 0, 0, 0), thresh=tolerance)
    return rgba


def convert(source: str, target: str, tolerance: int = WHITE_TOLERANCE) -> int:
    with Image.open(source) as gif:
        frames = []
        durations = []
        for frame in ImageSequence.Iterator(gif):
            durations.append(frame.info.get('duration', 100))
            frames.append(clear_background(frame, tolerance))
    frames[0].save(
        target,
        format='WEBP',
        save_all=True,
        append_images=frames[1:],
        duration=durations,
        loop=0,
        lossless=False,
        quality=90,
        method=6,
        allow_mixed=True,
    )
    return len(frames)


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('source')
    parser.add_argument('target')
    parser.add_argument('--tolerance', type=int, default=WHITE_TOLERANCE)
    args = parser.parse_args()
    count = convert(args.source, args.target, args.tolerance)
    print(f'{count} frames -> {args.target}')
