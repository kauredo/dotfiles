#!/usr/bin/env bash
set -euo pipefail
printf '{\n  "name": "tiny",\n  "scripts": { "dev": "vite", "build": "vite build", "test": "vitest run" }\n}\n' >package.json
