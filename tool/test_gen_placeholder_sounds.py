"""Tests des fonctions pures de gen_placeholder_sounds.py (#1493).

Lancement : python3 tool/test_gen_placeholder_sounds.py
"""

import os
import random
import sys
import tempfile
import unittest
import wave
from pathlib import Path

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import gen_placeholder_sounds as gen  # noqa: E402


class ToneTest(unittest.TestCase):
    def test_nombre_d_echantillons(self):
        samples = gen.tone(lambda t: 440.0, seconds=0.5, decay=0.0)
        self.assertEqual(len(samples), int(0.5 * gen.RATE))

    def test_enveloppe_decroissante(self):
        samples = gen.tone(lambda t: 440.0, seconds=0.2, decay=10.0)
        peak_early = max(abs(s) for s in samples[:200])
        peak_late = max(abs(s) for s in samples[-200:])
        self.assertLess(peak_late, peak_early)

    def test_bruit_nul_reste_dans_les_bornes(self):
        random.seed(1)
        samples = gen.tone(lambda t: 220.0, seconds=0.05, decay=0.0)
        self.assertTrue(all(-1.0 <= s <= 1.0 for s in samples))


class FadeEdgesTest(unittest.TestCase):
    def test_debut_et_fin_a_zero(self):
        s = gen.fade_edges([1.0] * 1000, ms=4)
        self.assertEqual(s[0], 0.0)
        self.assertEqual(s[-1], 0.0)

    def test_milieu_inchange(self):
        s = gen.fade_edges([1.0] * 1000, ms=4)
        self.assertEqual(s[500], 1.0)

    def test_signal_plus_court_que_le_fondu(self):
        s = gen.fade_edges([1.0, 1.0, 1.0], ms=4)
        self.assertEqual(len(s), 3)


class WriteTest(unittest.TestCase):
    def test_fichier_wav_mono_16_bits(self):
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / 'sub' / 'son.wav'
            gen.write(path, [0.0, 0.5, -0.5, 2.0])
            with wave.open(str(path), 'rb') as w:
                self.assertEqual(w.getnchannels(), 1)
                self.assertEqual(w.getsampwidth(), 2)
                self.assertEqual(w.getframerate(), gen.RATE)
                self.assertEqual(w.getnframes(), 4)

    def test_saturation_des_valeurs_hors_bornes(self):
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / 'clip.wav'
            gen.write(path, [5.0])
            with wave.open(str(path), 'rb') as w:
                raw = w.readframes(1)
            value = int.from_bytes(raw, 'little', signed=True)
            self.assertEqual(value, int(0.8 * 32767))


if __name__ == '__main__':
    unittest.main()
