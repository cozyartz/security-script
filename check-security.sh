#!/bin/bash

# Simple Security Check for andreacozart.me
# Handles common API issues

ZONE_ID="61748bd6d793ecc0072431e2d875a10d"

echo "🔍 Checking andreacozart.me security..."

# Check if jq is installed
if ! command -v jq &> /dev/null; then
    echo "Installing jq..."
    brew install jq 2>/dev/null || echo "Please install jq: brew install jq"
    exit 1
fi

# Validate API token
if [ -z "$CLOUDFLARE_API_TOKEN" ]; then
    echo "❌ Please set your API token:"
    echo "export CLOUDFLARE_API_TOKEN=your_token_here"
    exit 1
fi

# Test API connectivity
echo "Testing API connection..."
TEST_RESPONSE=$(curl -s -w "%{http_code}" \
    "https://api.cloudflare.com/client/v4/zones/$ZONE_ID" \
    -H "Authorization: Bearer $CLOUDFLARE_API_TOKEN" \
    -o /tmp/cf_test.json)

if [ "$TEST_RESPONSE" != "200" ]; then
    echo "❌ API Error (HTTP $TEST_RESPONSE)"
    echo "Response:"
    cat /tmp/cf_test.json 2>/dev/null || echo "No response"
    exit 1
fi

echo "✅ API connection successful"

# Check settings function
check_setting() {
    local setting=$1
    local name=$2
    
    local response=$(curl -s \
        "https://api.cloudflare.com/client/v4/zones/$ZONE_ID/settings/$setting" \
        -H "Authorization: Bearer $CLOUDFLARE_API_TOKEN")
    
    local success=$(echo "$response" | jq -r '.success // false')
    if [ "$success" = "true" ]; then
        local value=$(echo "$response" | jq -r '.result.value // .result.enabled // "unknown"')
        echo "• $name: $value"
    else
        echo "• $name: Error - $(echo "$response" | jq -r '.errors[0].message // "Unknown error"')"
    fi
}

echo ""
echo "📊 Current Security Settings:"
echo "=============================="

check_setting "ssl" "SSL Mode"
check_setting "always_use_https" "Always Use HTTPS"
check_setting "automatic_https_rewrites" "Auto HTTPS Rewrites"
check_setting "browser_check" "Browser Integrity Check"
check_setting "security_level" "Security Level"
check_setting "tls_1_3" "TLS 1.3"
check_setting "min_tls_version" "Minimum TLS Version"

echo ""
echo "🔒 HSTS Configuration:"
echo "====================="
HSTS_RESPONSE=$(curl -s \
    "https://api.cloudflare.com/client/v4/zones/$ZONE_ID/settings/security_header" \
    -H "Authorization: Bearer $CLOUDFLARE_API_TOKEN")

HSTS_SUCCESS=$(echo "$HSTS_RESPONSE" | jq -r '.success // false')
if [ "$HSTS_SUCCESS" = "true" ]; then
    echo "• Enabled: $(echo "$HSTS_RESPONSE" | jq -r '.result.value.enabled // false')"
    echo "• Max Age: $(echo "$HSTS_RESPONSE" | jq -r '.result.value.max_age // 0') seconds"
    echo "• Include Subdomains: $(echo "$HSTS_RESPONSE" | jq -r '.result.value.include_subdomains // false')"
    echo "• Preload: $(echo "$HSTS_RESPONSE" | jq -r '.result.value.preload // false')"
else
    echo "• Error getting HSTS settings"
fi

echo ""
echo "🛡️  WAF Status:"
echo "==============="
WAF_RESPONSE=$(curl -s \
    "https://api.cloudflare.com/client/v4/zones/$ZONE_ID/rulesets/phases/http_request_firewall_managed/entrypoint" \
    -H "Authorization: Bearer $CLOUDFLARE_API_TOKEN")

WAF_SUCCESS=$(echo "$WAF_RESPONSE" | jq -r '.success // false')
if [ "$WAF_SUCCESS" = "true" ]; then
    MANAGED_RULES=$(echo "$WAF_RESPONSE" | jq -r '.result.rules[]? | select(.action == "execute" and .action_parameters.id == "efb7b8c949ac4650a09736fc376e9aee") | .description // "Cloudflare Managed Ruleset"')
    if [ -n "$MANAGED_RULES" ]; then
        echo "• Managed Rules: ✅ Active"
    else
        echo "• Managed Rules: ❌ Not deployed"
    fi
else
    echo "• WAF: Not configured or error"
fi

echo ""
echo "🌐 Quick Tests:"
echo "==============="

# Test HTTPS
if curl -s -I "https://andreacozart.me" | grep -q "HTTP/2\|HTTP/1.1"; then
    echo "✅ HTTPS working"
else
    echo "❌ HTTPS test failed"
fi

# Test HTTP redirect
HTTP_STATUS=$(curl -s -o /dev/null -w "%{http_code}" "http://andreacozart.me")
if [ "$HTTP_STATUS" = "301" ] || [ "$HTTP_STATUS" = "302" ]; then
    echo "✅ HTTP to HTTPS redirect working ($HTTP_STATUS)"
else
    echo "⚠️  HTTP redirect status: $HTTP_STATUS"
fi

echo ""
echo "🔗 External Security Tests:"
echo "==========================="
echo "• Security Headers: https://securityheaders.com/?q=https://andreacozart.me"
echo "• SSL Labs: https://www.ssllabs.com/ssltest/analyze.html?d=andreacozart.me"

echo ""
echo "✅ Security check completed!"

# Cleanup
rm -f /tmp/cf_test.json
