#!/bin/bash

# Load environment variables and configure local development
# Usage: source dev_setup.sh [path/to/.env]

ENV_FILE="${1:-.env}"

if [[ ! -f "$ENV_FILE" ]]; then
    echo "Error: .env file not found at '$ENV_FILE'"
    return 1 2>/dev/null || exit 1
fi

# Load all variables from .env
set -a
source "$ENV_FILE"
set +a

# Local overrides
export ENABLE_LOG_COLORS="true"
export SERPER_TIMEOUT="0"

echo "✅ Loaded environment variables from: $ENV_FILE"

# Check for tavily-dev-tools updates
if command -v tavily-dev-tools &> /dev/null; then
    echo ""
    echo "📦 Checking tavily-dev-tools status..."
    tavily-dev-tools status
else
    echo "⚠️  tavily-dev-tools not found. Install it to get development utilities."
fi

# Authenticate with AWS
echo ""
echo "🔐 Authenticating with AWS..."
aws sso login --profile tavily-stage


aws-profile

source venv/bin/activate