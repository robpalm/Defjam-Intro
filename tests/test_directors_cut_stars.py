"""Integer model of the Director's Cut projection and rotation."""

import math
from pathlib import Path
import re
import unittest

TABLES = (Path(__file__).resolve().parents[1] / 'src/tables.s').read_text()


def seed_table(label, next_label):
    body = TABLES.split(label + ':', 1)[1].split(next_label + ':', 1)[0]
    result = []
    for value in re.findall(r'\$([0-9a-fA-F]{2})\b', body):
        n = int(value, 16)
        if n == 255:
            break
        result.append(n - 128)
    return result


def project(coordinate, depth):
    reciprocal = (6144000 + depth // 2) // depth
    return (coordinate * reciprocal + 32768) // 65536


def rotate(x, y, reversed_direction=False):
    if reversed_direction:
        y = -y
    x += (y + 64) >> 7
    y -= (x + 32) >> 6
    x += (y + 64) >> 7
    return x, -y if reversed_direction else y


class DirectorsCutStarsTests(unittest.TestCase):
    def test_births_span_full_viewport(self):
        xs = seed_table('StarSeedX', 'StarSeedY')
        ys = seed_table('StarSeedY', 'CopperHeadTemplate')
        points = [
            (150 + project(xs[i % len(xs)] * 184 + 1408, 13900),
             100 + project(ys[i % len(ys)] * 112, 13900))
            for i in range(math.lcm(len(xs), len(ys)))
        ]
        self.assertTrue(all(0 <= x < 320 and 0 <= y < 200 for x, y in points))
        self.assertLess(min(x for x, _ in points), 16)
        self.assertGreater(max(x for x, _ in points), 304)
        self.assertLess(min(y for _, y in points), 16)
        self.assertGreater(max(y for _, y in points), 184)
        self.assertLess(sum(130 <= x < 170 and 80 <= y < 120 for x, y in points), len(points) // 10)

    def test_projection_rounding_and_word_range(self):
        for depth in range(192, 14001, 37):
            reciprocal = (6144000 + depth // 2) // depth
            self.assertLess(reciprocal, 32768)
            for coord in (-32767, -24000, -8192, -500, 0, 500, 8192, 24000, 32767):
                result = project(coord, depth)
                self.assertLessEqual(abs(result - round(coord * 3000 / (32 * depth))), 1)
                self.assertTrue(-32768 <= result < 32768)

    def test_rotation_retains_radius_and_stays_in_word_range(self):
        for direction in (False, True):
            for start in ((24000, 0), (0, 14000), (-18000, 9000), (2000, -10000)):
                x, y = start
                radius = math.hypot(x, y)
                for _ in range(402):
                    x, y = rotate(x, y, direction)
                    self.assertLess(abs(math.hypot(x, y) - radius), 90)
                    self.assertTrue(-32768 <= x < 32768 and -32768 <= y < 32768)

    def test_new_stars_are_dim_and_grow_brighter(self):
        self.assertIn('$0182,$0444,$0184,$0999,$0186,$0fff', TABLES)


if __name__ == '__main__':
    unittest.main()
