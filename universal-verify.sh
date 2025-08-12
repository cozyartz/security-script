#!/bin/bash

# Universal Security Verification Script
# Usage: ./universal-verify.sh domain.com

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

echo "🔍 Checking security for $DOMAIN..."

# Function for API calls
api_call() {
    local endpoint=$1
    curl -s "$endpoint" \
        -H "X-Auth-Email: $CLOUDFLARE_EMAIL" \
        -H "X-Auth-Key: $CLOUDFLARE_API_KEY" \
        -H "Content-Type: application/json"
}

# Get Zone ID
ZONES_RESPONSE=$(api_call "https://api.cloudflare.com/client/v4/zones?name=$DOMAIN")
ZONE_ID=$(echo "$ZONES_RESPONSE" | jq -r ".result[] | select(.name == \"$DOMAIN\") | .id")

if [ -z "$ZONE_ID" ] || [ "$ZONE_ID" = "null" ]; then
    echo "❌ Could not find zone for $DOMAIN"
    exit 1
fi

echo "✅ Found zone: $ZONE_ID"

# Check settings function
check_setting() {
    local setting=$1
    local name=$2
    
    local response=$(api_call "https://api.cloudflare.com/client/v4/zones/$ZONE_ID/settings/$setting")
    local success=$(echo "$response" | jq -r '.success // false')
    
    if [ "$success" = "true" ]; then
        local value=$(echo "$response" | jq -r '.result.value // .result.enabled // "unknown"')
        echo "• $name: $value"
    else
        echo "• $name: Error"
    fi
}

echo ""
echo "📊 Security Settings for $DOMAIN:"
echo "================================="

check_setting "ssl" "SSL Mode"
check_setting "always_use_https" "Always Use HTTPS"
check_setting "automatic_https_rewrites" "Auto HTTPS Rewrites"
check_setting "browser_check" "Browser Integrity Check"
check_setting "security_level" "Security Level"
check_setting "tls_1_3" "TLS 1.3"
check_setting "min_tls_version" "Minimum TLS Version"

echo ""
echo "🔒 HSTS Status:"
HSTS_RESPONSE=$(api_call "https://api.cloudflare.com/client/v4/zones/$ZONE_ID/settings/security_header")
echo "• Enabled: $(echo "$HSTS_RESPONSE" | jq -r '.result.value.enabled // false')"
echo "• Max Age: $(echo "$HSTS_RESPONSE" | jq -r '.result.value.max_age // 0') seconds"

echo ""
echo "🔗 Test URLs:"
echo "• https://securityheaders.com/?q=https://$DOMAIN"
echo "• https://www.ssllabs.com/ssltest/analyze.html?d=$DOMAIN"
