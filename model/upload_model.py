#!/usr/bin/env python3
"""Upload local Triton model repo to S3."""
import argparse, subprocess, sys
from pathlib import Path

def get_bucket():
    try:
        r = subprocess.run(["terraform","output","-raw","model_bucket_name"],
            cwd="../terraform", capture_output=True, text=True, check=True)
        return r.stdout.strip()
    except Exception:
        return ""

def upload(local, bucket, prefix, dry_run):
    if not Path(local).exists():
        print(f"Not found: {local}. Run export_model.py first."); sys.exit(1)
    cmd = ["aws","s3","sync", str(local), f"s3://{bucket}/{prefix}/",
           "--exclude","*.pyc","--exclude","__pycache__/*","--only-show-errors"]
    if dry_run: cmd.append("--dryrun")
    print(f"Uploading {local} → s3://{bucket}/{prefix}/")
    subprocess.run(cmd, check=True)
    print("Upload complete.")

if __name__ == "__main__":
    p = argparse.ArgumentParser()
    p.add_argument("--bucket",  default=get_bucket())
    p.add_argument("--prefix",  default="model_repo")
    p.add_argument("--local",   default="./model_repo", type=Path)
    p.add_argument("--dry-run", action="store_true")
    args = p.parse_args()
    if not args.bucket:
        print("--bucket required"); sys.exit(1)
    upload(args.local, args.bucket, args.prefix, args.dry_run)
