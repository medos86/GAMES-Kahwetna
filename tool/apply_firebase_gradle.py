#!/usr/bin/env python3
"""Ajoute le plugin Google Services (Firebase) au projet Android généré (issue #1350).

Usage : python3 tool/apply_firebase_gradle.py <dossier android>

Ne fait rien sans app/google-services.json. Idempotent : relancer ne change rien.
Gère les variantes Gradle en Kotlin (.kts) et Groovy.
"""
import os
import re
import sys

PLUGIN_ID = 'com.google.gms.google-services'
VERSION = '4.4.2'


def insert_into_plugins(text, line):
    """Insère [line] juste après la première ligne « plugins { » du fichier."""
    match = re.search(r'^plugins\s*\{[ \t]*$', text, re.M)
    if match is None:
        return None
    return text[:match.end()] + '\n    ' + line + text[match.end():]


def patch(path, line):
    """Renvoie True si le fichier a été modifié."""
    if not os.path.exists(path):
        return False
    with open(path, encoding='utf-8') as handle:
        text = handle.read()
    if PLUGIN_ID in text:
        return False
    updated = insert_into_plugins(text, line)
    if updated is None:
        raise SystemExit('bloc plugins { introuvable dans ' + path)
    with open(path, 'w', encoding='utf-8') as handle:
        handle.write(updated)
    print('plugin Google Services ajouté dans ' + path)
    return True


def main(android_dir):
    if not os.path.exists(os.path.join(android_dir, 'app', 'google-services.json')):
        print('google-services.json absent : rien à faire')
        return 0
    settings_kts = os.path.join(android_dir, 'settings.gradle.kts')
    settings_groovy = os.path.join(android_dir, 'settings.gradle')
    if not (os.path.exists(settings_kts) or os.path.exists(settings_groovy)):
        raise SystemExit('settings.gradle(.kts) introuvable dans ' + android_dir)

    patch(settings_kts, f'id("{PLUGIN_ID}") version "{VERSION}" apply false')
    patch(settings_groovy, f"id '{PLUGIN_ID}' version '{VERSION}' apply false")
    patch(os.path.join(android_dir, 'app', 'build.gradle.kts'), f'id("{PLUGIN_ID}")')
    patch(os.path.join(android_dir, 'app', 'build.gradle'), f"id '{PLUGIN_ID}'")
    return 0


if __name__ == '__main__':
    if len(sys.argv) != 2:
        raise SystemExit('usage : apply_firebase_gradle.py <dossier android>')
    sys.exit(main(sys.argv[1]))
