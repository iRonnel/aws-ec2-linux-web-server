
#!/bin/bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SOURCE_DIR="$SCRIPT_DIR/../website"
WEB_ROOT="/var/www/html"

echo "=== PROJECT 02 DEPLOYMENT ==="

# Validate source files
for file in index.html style.css; do
    if [[ ! -s "$SOURCE_DIR/$file" ]]; then
        echo "ERROR: Missing or empty $file"
        exit 1
    fi
done

# Install Apache if necessary
if ! rpm -q httpd >/dev/null 2>&1; then
    sudo dnf install -y httpd
fi

# Deploy website files
sudo install -d -o root -g root -m 755 "$WEB_ROOT"

sudo install -o root -g root -m 644 \
    "$SOURCE_DIR/index.html" \
    "$SOURCE_DIR/style.css" \
    "$WEB_ROOT/"

# Validate and start Apache
sudo apachectl configtest
sudo systemctl enable --now httpd

# Verify HTTP connectivity
curl -fsS http://localhost/ >/dev/null
curl -fsS http://localhost/style.css >/dev/null

echo "SUCCESS: Website deployed and verified."
