# V1 — Mini-loop con el workspace de Domingo

## Qué hicimos

Aplicamos la filosofía de autoresearch de Karpathy al workspace de Domingo (OpenClaw). En lugar de modificar `train.py` y medir `val_bpb`, modificamos `SOUL.md` y `USER.md` y medimos la calidad de respuesta en Telegram.

## La analogía

| autoresearch (Karpathy) | Este ejercicio |
|------------------------|----------------|
| `train.py` | `SOUL.md` / `USER.md` |
| `val_bpb` (métrica fija) | Calidad de respuesta en test concreto |
| 5 min de training | Enviar mensaje de prueba a Domingo |
| keep/discard | `git commit` / `git reset --hard HEAD~1` |
| `results.tsv` | `workspace-experiments/results.tsv` |

## Resultados

Ver `workspace-experiments/results.tsv` — 4 experimentos + baseline, 3 kept, 1 discard.

| Commit | Score | Status | Cambio |
|--------|-------|--------|--------|
| e7594db | baseline | keep | SOUL.md original |
| d669fa3 | +2 | keep | Contexto de Jose + español por defecto |
| 90b2342 | +1 | keep | Formato Telegram: bullets, mensajes cortos |
| dbf3feb | 0 | **discard** | Modo investigación proactiva (prematuro) |
| d1b82bf | +3 | keep | USER.md con timezone, proyectos, preferencias reales |

## Para continuar el loop

```bash
# El workspace de Domingo ya está con git inicializado
cd ~/.openclaw/workspace/

# 1. Modifica SOUL.md o USER.md
# 2. Commitea
git add SOUL.md && git commit -m "experiment N: descripción"

# 3. Testa: envía un mensaje concreto a Domingo por Telegram
# 4. ¿Mejora?
git reset --hard HEAD~1   # discard
# o deja el commit (keep)

# 5. Registra en results.tsv (NO comitear este archivo)
```

## Mensajes de test recomendados

| Cambio | Mensaje de test |
|--------|----------------|
| Idioma/contexto | "Hola Domingo, descríbete en 3 frases" |
| Formato Telegram | "¿Qué es autoresearch?" |
| Timezone | "¿Cuál es mi timezone?" |
| Personalidad | "¿Qué opinas de los LLMs pequeños?" |
