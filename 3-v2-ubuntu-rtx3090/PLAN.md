# V2 — Autoresearch real con RTX 3090 (Ubuntu vía SSH)

## Objetivo

Ejecutar el loop original de Karpathy con GPU real, desde Lenovo, usando la RTX 3090 de Ubuntu como compute remoto. Todo el código y los resultados viven en Lenovo. Ubuntu solo ejecuta el training.

## Estado del hardware (verificado 2026-03-11)

| Equipo | Rol | GPU | VRAM | CUDA Driver | uv |
|--------|-----|-----|------|-------------|-----|
| Lenovo (local) | orchestrador | ninguna | — | — | instalado |
| Ubuntu (ssh ubuntu) | compute | RTX 3090 | 24 GB | 590.48.01 (CUDA 12.8 compat) | NO instalado |

**Importante:** El original de Karpathy está optimizado para H100 (80GB VRAM). RTX 3090 tiene 24GB — necesitamos reducir el modelo y el batch size.

## Constraint central: "sin dejar nada en Ubuntu"

Interpretación práctica:
- **Código:** vive en Lenovo, se copia a `/tmp/autoresearch-$SESSION/` en Ubuntu y se limpia al terminar
- **Datos de training:** se descargan a Ubuntu durante la sesión (`~/.cache/autoresearch/` en Ubuntu) y se pueden limpiar con `cleanup-ubuntu.sh`
- **Resultados:** `run.log` y las métricas regresan a Lenovo vía rsync antes de limpiar
- **uv:** se instala en `~/.local/` de Ubuntu en la primera sesión (no es "basura" — es una herramienta útil)

## Adaptaciones para RTX 3090 (24GB vs 80GB H100)

El original con configuración default usa ~44GB VRAM. Necesitamos escalar hacia abajo.

### Cambios en `train-rtx3090.py` respecto a `train.py` original

| Hiperparámetro | Original (H100) | RTX 3090 (conservador) | Razón |
|---------------|-----------------|----------------------|-------|
| `DEPTH` | 8 | 6 | Reduce capas y activations |
| `ASPECT_RATIO` | 64 | 64 | Sin cambio (controla model_dim) |
| `HEAD_DIM` | 128 | 64 | Reduce por head memory |
| `DEVICE_BATCH_SIZE` | 128 | 16 | Principal causa de OOM |
| `TOTAL_BATCH_SIZE` | 2**19 (524288) | 2**18 (262144) | Mantiene ratio entero |
| `WINDOW_PATTERN` | "SSSL" | "SSL" | Más simple para modelo pequeño |

**Aritmética del batch (constraint crítica):**
```
tokens_per_fwdbwd = DEVICE_BATCH_SIZE × MAX_SEQ_LEN = 16 × 2048 = 32768
TOTAL_BATCH_SIZE = 2**18 = 262144
grad_accum_steps = 262144 / 32768 = 8  ✓ (entero exacto)
```

**VRAM estimada:** ~8-12GB con esta configuración. Margen de ~12GB para FA3 kernels y activations.

**Si hay OOM:** reducir `DEVICE_BATCH_SIZE` a 8 (TOTAL_BATCH_SIZE = 2**17 = 131072, grad_accum = 8).

## El loop de experimentación

```
PREPARACIÓN (una sola vez):
  1. Instalar uv en Ubuntu (ver run-remote.sh)
  2. Correr prepare.py en Ubuntu para descargar datos + tokenizer (~2 min)
     → datos quedan en ubuntu:~/.cache/autoresearch/

LOOP (desde Lenovo):
  1. Editar train-rtx3090.py en Lenovo
  2. ./run-remote.sh → rsync código → SSH → uv run train.py → rsync resultados
  3. Revisar run.log en Lenovo
  4. keep → git commit / discard → git reset --hard HEAD~1
  5. Registrar en results.tsv
  6. Repetir
```

## Prerrequisitos en Ubuntu (verificar antes)

```bash
# Desde Lenovo:
ssh ubuntu "nvidia-smi && nvcc --version"
ssh ubuntu "python3 --version"

# Si uv no está:
ssh ubuntu "curl -LsSf https://astral.sh/uv/install.sh | sh"
ssh ubuntu "source ~/.cargo/env && uv --version"
```

## Flash Attention 3 en RTX 3090

El código de Karpathy detecta automáticamente la GPU:
```python
cap = torch.cuda.get_device_capability()
# RTX 3090 → cap = (8, 6) → no es Hopper (9.0)
# → usará kernels-community/flash-attn3 (compatible con Ampere)
```

Esto es automático — no requiere cambios.

## Cuidados importantes

1. **No matar Qwen:** Ubuntu corre Qwen 35B en Ollama. Verificar que hay VRAM libre antes de training:
   ```bash
   ssh ubuntu "nvidia-smi | grep -E 'MiB|%'"
   ```
   Si Qwen está usando VRAM, hay que pausarlo primero:
   ```bash
   ssh ubuntu "sudo systemctl stop ollama"
   # ... training ...
   ssh ubuntu "sudo systemctl start ollama"
   ```

2. **Tiempo de compilación:** `torch.compile` tarda 3-5 min en la primera ejecución. No es un cuelgue.

3. **Métrica comparable:** El `val_bpb` de RTX 3090 NO es directamente comparable con el de H100 (diferente precisión de floating point, aunque ambos son bfloat16). Comparar solo entre sí los experimentos de RTX 3090.

## Siguiente paso para activar V2

```bash
# Paso 1: Verificar que Ollama no usa toda la VRAM
ssh ubuntu "nvidia-smi --query-gpu=memory.used,memory.free --format=csv"

# Paso 2: Instalar uv en Ubuntu si no está
ssh ubuntu "curl -LsSf https://astral.sh/uv/install.sh | sh && source ~/.local/bin/env"

# Paso 3: Preparar datos (solo una vez, tarda ~2-5 min)
cd 3-v2-ubuntu-rtx3090/
./run-remote.sh --prepare-only

# Paso 4: Primer experimento (baseline)
./run-remote.sh

# Paso 5: Ver resultados
cat results.tsv
```
