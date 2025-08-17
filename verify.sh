#!/bin/bash

# Sentient iOS App File Verification Script
# Checks that all expected Swift files exist in the project structure

set -e

# Colors for output
GREEN='\033[0;32m'
RED='\033[0;31m'
NC='\033[0m' # No Color

# Function to check if file exists and print result
check_file() {
    local file_path="$1"
    local file_name="$2"
    
    if [[ -f "$file_path" ]]; then
        echo -e "${GREEN}✅${NC} $file_name"
        return 0
    else
        echo -e "${RED}❌${NC} $file_name"
        return 1
    fi
}

echo "🔍 Verifying Sentient iOS App Structure..."
echo "=========================================="

# Track overall success
all_files_exist=true

# Check App directory
echo ""
echo "📱 App Directory:"
check_file "Sentient/App/SentientApp.swift" "App/SentientApp.swift" || all_files_exist=false

# Check Core directory
echo ""
echo "🔧 Core Directory:"
check_file "Sentient/Core/AppState.swift" "Core/AppState.swift" || all_files_exist=false
check_file "Sentient/Core/Models.swift" "Core/Models.swift" || all_files_exist=false

# Check Networking directory
echo ""
echo "🌐 Networking Directory:"
check_file "Sentient/Networking/APIClient.swift" "Networking/APIClient.swift" || all_files_exist=false
check_file "Sentient/Networking/EventSource.swift" "Networking/EventSource.swift" || all_files_exist=false

# Check Features directory
echo ""
echo "🎯 Features Directory:"
check_file "Sentient/Features/Health/HealthView.swift" "Features/Health/HealthView.swift" || all_files_exist=false
check_file "Sentient/Features/Dashboard/DashboardView.swift" "Features/Dashboard/DashboardView.swift" || all_files_exist=false
check_file "Sentient/Features/OrganDetail/OrganDetailView.swift" "Features/OrganDetail/OrganDetailView.swift" || all_files_exist=false
check_file "Sentient/Features/Stream/StreamView.swift" "Features/Stream/StreamView.swift" || all_files_exist=false

echo ""
echo "=========================================="

# Final result
if [[ "$all_files_exist" == true ]]; then
    echo -e "${GREEN}🎉 All files verified successfully!${NC}"
    echo "✅ Sentient iOS app structure is complete"
    exit 0
else
    echo -e "${RED}❌ Some files are missing!${NC}"
    echo "Please check the missing files above and create them"
    exit 1
fi
