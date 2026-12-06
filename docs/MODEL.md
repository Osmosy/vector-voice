# Модель GigaAM v4 (RNNT, int8)

## Файлы

Кладутся в `android/app/src/main/assets/models/gigaam-v4/` (в git не хранятся, 249 МБ).

| Файл | Байт | SHA-256 |
|---|---:|---|
| `encoder.int8.onnx` | 242 986 632 | `1af20471da2556a18af2438b0729c62a020475f72b2f4fce5e01b6fc8f4357c3` |
| `decoder.onnx` | 6 417 298 | `db691eda65d762e8aeab25b58ccbc6d23d535ff584823b25b8de59d4441df26c` |
| `tokens.txt` | 5 961 (1024 строки) | `612c6364586d5f263bff74576767e4282729f1bc7ff89d112ac2300cead6f0d9` |

Эти же хеши зашиты в `android/scripts/download-model.sh` апстрима — там они пиннятся, но
релиз-тег `model-gigaam-v4-rnnt-int8-pc-r3` на GitHub отдаёт 404. Поэтому модель берётся из
официального APK (проверенного по `SHA256SUMS` релиза) либо из релиза `model-gigaam-v4` этого
репозитория.

## Контракт графов

| | encoder | decoder |
|---|---|---|
| вход | `pcm` FLOAT[1,1,samples] | `projected` FLOAT[1,batch,time,320], `lengths` INT64[batch] |
| выход | `encoded_len` INT64[1], `head_outputs` FLOAT[1,batch,frames,320] | `tokens` INT64[emissions], `frames` INT64[emissions] |
| producer | `onnx.quantize` (onnxruntime.quant) | `pytorch 2.9.1` |
| узлов | 6349 | 78 |
| инициализаторы | 649 (276 INT8, 371 FLOAT) | 10 |
| квантование | динамическое: `MatMulInteger` + `DynamicQuantizeLinear` | нет |

Лексикон — 1024 строки SentencePiece; в коде стоит жёсткая проверка `pieces.size == 1024`
(`GigaAmRecognizer.kt`).

## Как получить модель

**Вариант 1 — из официального APK** (проверено):

```bash
curl -LO https://github.com/amidexe/govorun-lite/releases/download/v2.2.29/Govorun-Android-2.2.29.apk
unzip Govorun-Android-2.2.29.apk 'assets/models/gigaam-v4/*' -d /tmp/gv
sha256sum /tmp/gv/assets/models/gigaam-v4/*   # сверить с таблицей выше
```

**Вариант 2 — экспорт из HF** (независимая ветка):

```bash
pip install gigaam
python - <<'PY'
import gigaam
gigaam.load_model("v4_rnnt").to_onnx("onnx")   # encoder/decoder/tokens
PY
# затем динамическое квантование энкодера весами до int8
```

Критерий приёмки экспорта — не хеш (он не совпадёт), а совпадение текста с эталоном на
`assets/benchmark.wav` и `benchmark_long.wav` и латентность ≤ +10%.
