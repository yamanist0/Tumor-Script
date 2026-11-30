# Llama example in pure TumorScript

From the repository root, run the example with `model.safetensors`,
`config.json`, and `vocab.json` in this directory:

```powershell
lua main.lua examples/gpt/llama2.tmq
```

You can also use the compiled interpreter:

```powershell
bin/tumorscript.exe examples/gpt/llama2.tmq
```

Enter a prompt and press Enter. An empty prompt uses the beginning token. The
program displays progress through all 30 layers and generates up to four new
tokens, printing each on its own line. This implementation uses no native
matrix acceleration, so even one token can take a long time. The model runs
again for every input token.

The example expects the 576-dimensional, 30-layer BF16 model in this
directory. Tensor offsets are embedded from the header of this
`model.safetensors`; a different checkpoint requires updating the offsets and
dimensions. `pytorch_model.bin` is not needed. BF16 weights are read directly
from the file. The conversion to float32 is approximate and uses the high bits
of adjacent BF16 values. The tokenizer uses the BPE ranks in the vocabulary,
but does not implement every preprocessing step or special-token rule from the
Hugging Face tokenizer.

Activations, intermediate weight arrays, and attention caches are ordinary
TumorScript values. Reads can mutate them, so results, tokens, or execution can
change over time. The model file is never written; matrices reread their
weights from disk, while the attention cache remains in memory during
generation.
