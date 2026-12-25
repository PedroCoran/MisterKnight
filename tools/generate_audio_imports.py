#!/usr/bin/env python3
"""Gera arquivos .import do Godot 4 para todos os WAV em assets/audio."""

import os
import uuid

AUDIO_DIR = "assets/audio"


def make_import(path):
    """Cria um .import para um arquivo de áudio (WAV -> AudioStreamSample)."""
    uid = str(uuid.uuid4())
    content = f"""[removal]
importer="wav"
type="AudioStreamSample"
uid="{uid}"

[params]
loop_mode="0"
loop_offset="0.0"
pcm_channels="1"
force_mono="false"
quality="0"
save_as_sample="false"
"""
    import_path = path + ".import"
    with open(import_path, "w", encoding="utf-8") as f:
        f.write(content)


count = 0
for root, dirs, files in os.walk(AUDIO_DIR):
    for fname in files:
        if fname.endswith(".wav") and not fname.endswith(".wav.import"):
            wav_path = os.path.join(root, fname)
            make_import(wav_path)
            count += 1
            print("Import:", wav_path + ".import")

print("Total .import criados:", count)
