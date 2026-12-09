# Model downloads

kranval does not commit model weights to Git. The model manager uses the same standard caches as the underlying engines, so models are not downloaded twice.

## Whisper

Whisper checkpoints are fetched using the model URLs and SHA-256 hashes published by the installed openai-whisper package. Downloads are written to a temporary .part file and renamed only after the checksum passes. If a download is interrupted, the next attempt requests the remaining byte range when the server supports HTTP Range.

Cache directory:

    ~/.cache/whisper

## Qwen3-ASR

Qwen3-ASR snapshots are downloaded with Hugging Face Hub. The app's status check expects model configuration, tokenizer vocabulary/merges and at least one safetensors weight file before reporting the model as available.

Cache directory:

    ~/.cache/huggingface/hub

Hugging Face Hub manages its own partial-download and Xet cache state. Do not manually delete incomplete cache blobs while a transfer is active.

## Offline use

Once a model is fully cached, the app can use it without contacting the model host. An offline installation on another Mac requires transferring a complete model cache or importing a future kranval model package. A partially downloaded cache is not a complete offline model.

## Troubleshooting

- If the model host is unreachable, keep the partial cache and retry later.
- Verify that the Mac has enough free space before downloading Large-v3 or Qwen3-ASR.
- Do not copy model weights into Git.
- If the UI says a model is not loaded, check that all tokenizer/configuration files as well as weights are present.

Qwen model snapshots are pinned to immutable Hugging Face commit IDs. See THIRD_PARTY_NOTICES.md for the exact revisions.
