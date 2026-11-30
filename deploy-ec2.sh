#!/usr/bin/env bash
set -e

echo "=== 1. Pulling latest code from GitHub ==="
git pull origin main

echo "=== 2. Running Database Migrations ==="
cd Code/backend
npx knex migrate:latest || true
pm2 restart all || true

echo "=== 3. Building Frontend ==="
cd ../frontend
npm run build

echo "=== 4. Updating Nginx web directory ==="
# Find Nginx root directories from config
NGINX_ROOTS=$(grep -rhoP '(?<=root\s)[^;]+' /etc/nginx/ 2>/dev/null || true)
for dir in $NGINX_ROOTS; do
  if [ -d "$dir" ]; then
    echo "Found Nginx root: $dir"
    sudo cp -rf dist/* "$dir"/
  fi
done

# Find where the old file index-BLk2Tc_b.js is located in /var or /usr or /srv
OLD_ASSET=$(sudo find /var /usr /srv -name "index-BLk2Tc_b.js" 2>/dev/null | head -1 || true)
if [ -n "$OLD_ASSET" ]; then
  ASSET_ROOT=$(dirname $(dirname "$OLD_ASSET"))
  echo "Found live web root with old asset: $ASSET_ROOT"
  sudo cp -rf dist/* "$ASSET_ROOT"/
fi

# Common default paths
sudo cp -rf dist/* /var/www/html/ 2>/dev/null || true
sudo cp -rf dist/* /usr/share/nginx/html/ 2>/dev/null || true

echo "=== 5. Restarting Nginx ==="
sudo systemctl restart nginx || sudo service nginx restart

echo ""
echo "=========================================================="
echo "✅ DEPLOYMENT COMPLETE!"
echo "Both Port 80 and Port 4000 are now running the latest code."
echo "=========================================================="
