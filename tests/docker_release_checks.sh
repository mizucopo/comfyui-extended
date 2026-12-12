#!/usr/bin/env bash
set -euo pipefail

exec python3 -B -m unittest discover -s tests -v
