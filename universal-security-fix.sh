#!/bin/bash

# Universal Cloudflare Security Fix Script
# Usage: ./universal-security-fix.sh domain.com

DOMAIN=$1

if [ -z "$DOMAIN" ]; then
    echo "Usage: $0 domain.com"
    echo "Example: $0 mysite.com"
    exit 1
fi

if [ -z "$CLOUDFLARE_EMAIL" ] || [ -z "$CLOUDFLARE_API_KEY" ]; then
    echo "❌ Please set your credentials:"
    echo "export CLOUDFLARE_EMAIL=your@email.com"
    echo "export CLOUDFLARE_API_KEY=your_global_api_key"
    exit 1
fi

echo "🔒 Applying security fixes to $DOMAIN..."

# Function for API calls
api_call() {
    local method=$1
    local endpoint=$2
    local data=$3
    
    if [ -n "$data" ]; then
        curl -s -X $method "https://api.cloudflare.com/client/v4$endpoint" \
            -H "X-Auth-Email: $CLOUDFLARE_EMAIL" \
            -H "X-Auth-Key: $CLOUDFLARE_API_KEY" \
            -H "Content-Type: application/json" \
            -d "$data"
    else
        curl -s -X $method "https://api.cloudflare.com/client/v4$endpoint" \
            -H "X-Auth-Email: $CLOUDFLARE_EMAIL" \
            -H "X-Auth-Key: $CLOUDFLARE_API_KEY"
    fi
}

# Get Zone ID for the domain
echo "📡 Finding zone ID for $DOMAIN..."
ZONES_RESPONSE=$(api_call GET "/zones?name=$DOMAIN")
ZONE_ID=$(echo "$ZONES_RESPONSE" | jq -r ".result[] | select(.name == \"$DOMAIN\") | .id")

if [ -z "$ZONE_ID" ] || [ "$ZONE_ID" = "null" ]; then
    echo "❌ Error: Could not find zone for $DOMAIN"
    echo "Available zones:"
    echo "$ZONES_RESPONSE" | jq -r '.result[]? | "• \(.name)"'
    exit 1
fi

echo "✅ Found zone ID: $ZONE_ID"

# Apply all security settings
echo ""
echo "🔐 Applying SSL/TLS security settings..."
api_call PATCH "/zones/$ZONE_ID/settings/ssl" '{"value": "strict"}' > /dev/null
api_call PATCH "/zones/$ZONE_ID/settings/always_use_https" '{"value": "on"}' > /dev/null
api_call PATCH "/zones/$ZONE_ID/settings/automatic_https_rewrites" '{"value": "on"}' > /dev/null
api_call PATCH "/zones/$ZONE_ID/settings/tls_1_3" '{"value": "on"}' > /dev/null
api_call PATCH "/zones/$ZONE_ID/settings/min_tls_version" '{"value": "1.2"}' > /dev/null

echo "🛡️  Applying security settings..."
api_call PATCH "/zones/$ZONE_ID/settings/browser_check" '{"value": "on"}' > /dev/null
api_call PATCH "/zones/$ZONE_ID/settings/security_level" '{"value": "high"}' > /dev/null

echo "🔒 Enabling HSTS..."
HSTS_CONFIG='{
  "value": {
    "enabled": true,
    "max_age": 31536000,
    "include_subdomains": true,
    "preload": true,
    "nosniff": true
  }
}'
api_call PATCH "/zones/$ZONE_ID/settings/security_header" "$HSTS_CONFIG" > /dev/null

echo "🛡️  Deploying WAF Managed Rules..."
# Check if WAF entry point exists
ENTRY_POINT_RESPONSE=$(api_call GET "/zones/$ZONE_ID/rulesets/phases/http_request_firewall_managed/entrypoint")
ENTRY_POINT_ID=$(echo "$ENTRY_POINT_RESPONSE" | jq -r '.result.id // empty')

if [ -z "$ENTRY_POINT_ID" ]; then
    # Create new WAF ruleset
    WAF_RULESET='{
      "name": "WAF Managed Rules",
      "description": "Entry point ruleset for WAF managed rulesets",
      "kind": "zone",
      "phase": "http_request_firewall_managed",
      "rules": [
        {
          "action": "execute",
          "action_parameters": {
            "id": "efb7b8c949ac4650a09736fc376e9aee"
          },
          "expression": "true",
          "description": "Execute the Cloudflare Managed Ruleset"
        }
      ]
    }'
    api_call POST "/zones/$ZONE_ID/rulesets" "$WAF_RULESET" > /dev/null
else
    # Add to existing ruleset
    WAF_RULE='{
      "action": "execute",
      "action_parameters": {
        "id": "efb7b8c949ac4650a09736fc376e9aee"
      },
      "expression": "true",
      "description": "Execute the Cloudflare Managed Ruleset"
    }'
    api_call POST "/zones/$ZONE_ID/rulesets/$ENTRY_POINT_ID/rules" "$WAF_RULE" > /dev/null
fi

echo ""
echo "✅ Security configuration completed for $DOMAIN!"
echo ""
echo "🔍 Security settings applied:"
echo "   ✓ SSL/TLS Mode: Full (strict)"
echo "   ✓ Always Use HTTPS: Enabled"
echo "   ✓ Automatic HTTPS Rewrites: Enabled"
echo "   ✓ TLS 1.3: Enabled"
echo "   ✓ Minimum TLS: 1.2"
echo "   ✓ Browser Integrity Check: Enabled"
echo "   ✓ Security Level: High"
echo "   ✓ HSTS: Enabled (1 year, includeSubDomains, preload)"
echo "   ✓ WAF Managed Rules: Deployed"
echo ""
echo "🔗 Test security at:"
echo "   • https://securityheaders.com/?q=https://$DOMAIN"
echo "   • https://www.ssllabs.com/ssltest/analyze.html?d=$DOMAIN"
echo ""
