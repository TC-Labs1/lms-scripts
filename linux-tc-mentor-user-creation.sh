#!/usr/bin/env bash
#
# Techcake — mentor access bootstrap
# Creates the 'tc-mentor' Linux user, grants sudo, and installs the
# Techcake mentor SSH public key so trainers can verify your work.
#
# Usage (review this file first, then run as root):
#   sudo bash setup-tc-mentor.sh
#
# Safe to run more than once (idempotent).
# --------------------------------------------------------------------

set -euo pipefail

# === Techcake mentor public key =====================================
# Replace the line below with the real Techcake mentor public key
# before hosting this script. Students must NOT edit it.
MENTOR_PUBKEY="ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIKJWogU3OlpRLeMyIIHkcAa/TC4JJZS2Su8LY6aKlEF8 tc-mentor@tc"
# ====================================================================

MENTOR_USER="tc-mentor"

# --- must be root ---------------------------------------------------
if [[ "$(id -u)" -ne 0 ]]; then
  echo "ERROR: run this script with sudo:  sudo bash setup-tc-mentor.sh" >&2
  exit 1
fi

# --- sanity check the key was set -----------------------------------
if [[ "$MENTOR_PUBKEY" == *REPLACE_WITH_TECHCAKE_MENTOR_PUBLIC_KEY* ]]; then
  echo "ERROR: this script is missing the real mentor public key." >&2
  echo "       Download the official copy from the Techcake LMS link." >&2
  exit 1
fi

# --- create the user (idempotent) -----------------------------------
if id "$MENTOR_USER" &>/dev/null; then
  echo "User '$MENTOR_USER' already exists — continuing."
else
  useradd --create-home --shell /bin/bash "$MENTOR_USER"
  echo "Created user '$MENTOR_USER'."
fi

# --- grant sudo (wheel group + NOPASSWD for key-only access) --------
usermod -aG wheel "$MENTOR_USER"
cat > /etc/sudoers.d/"$MENTOR_USER" <<EOF
$MENTOR_USER ALL=(ALL) NOPASSWD:ALL
EOF
chmod 0440 /etc/sudoers.d/"$MENTOR_USER"
# validate sudoers so we never leave a broken file
visudo -cf /etc/sudoers.d/"$MENTOR_USER" >/dev/null

# --- install the mentor public key ----------------------------------
HOME_DIR="$(eval echo "~$MENTOR_USER")"
SSH_DIR="$HOME_DIR/.ssh"
AUTH_KEYS="$SSH_DIR/authorized_keys"

mkdir -p "$SSH_DIR"
# add the key only if it isn't already present
touch "$AUTH_KEYS"
if ! grep -qF "$MENTOR_PUBKEY" "$AUTH_KEYS"; then
  echo "$MENTOR_PUBKEY" >> "$AUTH_KEYS"
  echo "Installed mentor public key."
else
  echo "Mentor public key already present."
fi

chmod 700 "$SSH_DIR"
chmod 600 "$AUTH_KEYS"
chown -R "$MENTOR_USER":"$MENTOR_USER" "$SSH_DIR"

echo
echo "Done. The Techcake mentor can now log in as '$MENTOR_USER' to verify your work."
