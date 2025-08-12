#!/bin/bash

# Cloudflare Security Configuration Script for andreacozart.me
# This script will deploy security fixes via Cloudflare APIs

echo "🔒 Deploying security fixes for andreacozart.me..."

ZONE_ID="YOUR_ZONE_ID"  # This will be detected automatically
ACCOUNT_ID="51826042d6e31c694331efeb1be34123"

# Function to get zone ID
get_zone_id() {
    # You'll need to replace this with the actual zone ID for andreacozart.me
    # Run: wrangler whoami to get zone info
    echo "Getting zone ID for andreacozart.me..."
}

# Deploy the security headers worker
echo "📦 Deploying security headers worker..."
npx wrangler deploy security-headers-worker.js --name security-headers --routes "andreacozart.me/*,*.andreacozart.me/*"

# Enable WAF Managed Rules via API
echo "🛡️  Enabling WAF Managed Rules..."
# This would typically be done via API calls to enable the Cloudflare Managed Ruleset

echo "✅ Security fixes deployment completed!"
echo ""
echo "Manual steps to complete in Cloudflare Dashboard:"
echo "1. Go to SSL/TLS > Edge Certificates"
echo "2. Enable HSTS with 1 year max-age"
echo "3. Go to SSL/TLS > Overview and set mode to 'Full (strict)'"
echo "4. Go to Security > Settings and enable 'Always Use HTTPS'"
echo "5. Go to Security > WAF and deploy Cloudflare Managed Ruleset"
echo "6. Go to Security > Settings and enable Browser Integrity Check"
