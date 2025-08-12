#!/bin/bash

# Debug API Issues for andreacozart.me security check

echo "🔧 Debugging Cloudflare API connection..."

# Check if API token is set
if [ -z "$CLOUDFLARE_API_TOKEN" ]; then
    echo "❌ CLOUDFLARE_API_TOKEN not set"
    echo "Run: export CLOUDFLARE_API_TOKEN=your_token"
    exit 1
fi

echo "✅ API token is set"

# Test basic API connectivity
echo ""
echo "Testing basic API access..."
BASIC_TEST=$(curl -s -w "%{http_code}" \
    "https://api.cloudflare.com/client/v4/user/tokens/verify" \
    -H "Authorization: Bearer $CLOUDFLARE_API_TOKEN" \
    -o /tmp/token_test.json)

echo "Token verification status: $BASIC_TEST"

if [ "$BASIC_TEST" = "200" ]; then
    echo "✅ API token is valid"
    cat /tmp/token_test.json | jq '.result' 2>/dev/null || cat /tmp/token_test.json
else
    echo "❌ API token verification failed"
    echo "Response:"
    cat /tmp/token_test.json 2>/dev/null
    echo ""
    echo "💡 Your token needs these permissions:"
    echo "   • Zone:Zone:Read"
    echo "   • Zone:Zone Settings:Read"
    echo "   • Account:Cloudflare Workers:Read (optional)"
    echo ""
    echo "🔗 Create token at: https://dash.cloudflare.com/profile/api-tokens"
    exit 1
fi

# Test zone access
echo ""
echo "Testing zone access..."
ZONE_TEST=$(curl -s -w "%{http_code}" \
    "https://api.cloudflare.com/client/v4/zones" \
    -H "Authorization: Bearer $CLOUDFLARE_API_TOKEN" \
    -o /tmp/zones_test.json)

echo "Zone list status: $ZONE_TEST"

if [ "$ZONE_TEST" = "200" ]; then
    echo "✅ Can access zones"
    # Find andreacozart.me
    ZONE_INFO=$(cat /tmp/zones_test.json | jq -r '.result[] | select(.name == "andreacozart.me") | "ID: \(.id) | Status: \(.status)"')
    if [ -n "$ZONE_INFO" ]; then
        echo "✅ Found andreacozart.me: $ZONE_INFO"
    else
        echo "❌ andreacozart.me not found in accessible zones"
        echo "Available zones:"
        cat /tmp/zones_test.json | jq -r '.result[]? | "• \(.name) (\(.id))"' 2>/dev/null
    fi
else
    echo "❌ Cannot access zones"
    cat /tmp/zones_test.json 2>/dev/null
fi

# Test specific zone settings
ZONE_ID="61748bd6d793ecc0072431e2d875a10d"
echo ""
echo "Testing zone settings access..."
SETTINGS_TEST=$(curl -s -w "%{http_code}" \
    "https://api.cloudflare.com/client/v4/zones/$ZONE_ID/settings/ssl" \
    -H "Authorization: Bearer $CLOUDFLARE_API_TOKEN" \
    -o /tmp/settings_test.json)

echo "Zone settings status: $SETTINGS_TEST"

if [ "$SETTINGS_TEST" = "200" ]; then
    echo "✅ Can access zone settings"
    SSL_MODE=$(cat /tmp/settings_test.json | jq -r '.result.value')
    echo "Current SSL mode: $SSL_MODE"
elif [ "$SETTINGS_TEST" = "403" ]; then
    echo "❌ Permission denied - token needs Zone:Zone Settings:Read permission"
elif [ "$SETTINGS_TEST" = "404" ]; then
    echo "❌ Zone not found - check if zone ID is correct"
else
    echo "❌ Unexpected error"
    cat /tmp/settings_test.json 2>/dev/null
fi

echo ""
echo "🔧 Next steps:"
if [ "$SETTINGS_TEST" = "200" ]; then
    echo "✅ API is working! You can run the security check."
else
    echo "❌ Fix the API token permissions first:"
    echo "   1. Go to https://dash.cloudflare.com/profile/api-tokens"
    echo "   2. Create new token with:"
    echo "      • Zone:Zone:Read"
    echo "      • Zone:Zone Settings:Read"
    echo "   3. Zone Resources: Include - Specific zone - andreacozart.me"
fi

# Cleanup
rm -f /tmp/token_test.json /tmp/zones_test.json /tmp/settings_test.json
