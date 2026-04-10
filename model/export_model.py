#!/usr/bin/env python3
"""Download facebook/bart-large-cnn and export to ONNX for Triton."""
import argparse, sys
from pathlib import Path

def export(model_id, output_dir):
    try:
        from optimum.onnxruntime import ORTModelForSeq2SeqLM
        from transformers import AutoTokenizer
    except ImportError:
        print("Run: pip install -r requirements.txt")
        sys.exit(1)

    out = Path(output_dir) / "summarizer" / "1"
    out.mkdir(parents=True, exist_ok=True)
    print(f"Exporting {model_id} to ONNX (this takes a few minutes)...")
    model = ORTModelForSeq2SeqLM.from_pretrained(model_id, export=True)
    AutoTokenizer.from_pretrained(model_id).save_pretrained(str(out))
    model.save_pretrained(str(out))
    print(f"Done → {out}")

if __name__ == "__main__":
    p = argparse.ArgumentParser()
    p.add_argument("--model-id", default="facebook/bart-large-cnn")
    p.add_argument("--output",   default="./model_repo", type=Path)
    args = p.parse_args()
    export(args.model_id, args.output)
