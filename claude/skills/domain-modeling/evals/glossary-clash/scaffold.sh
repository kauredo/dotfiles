#!/usr/bin/env bash
set -euo pipefail
cat >GLOSSARY.md <<'MD'
# Glossary

**Customer**: the organisation that pays for the subscription. One per invoice.
**User**: a person who signs in. A Customer has many Users.
**Seat**: a paid slot a User occupies. Billing counts Seats, not Users.
MD
