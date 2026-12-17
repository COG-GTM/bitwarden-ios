#!/bin/bash
# Test runner pre-action: give the test simulator the en/US locale that TestPlans/BitwardenKit-*.xctestplan selects.
set -euo pipefail
xcrun simctl spawn "$SIMULATOR_UDID" defaults write -g AppleLanguages -array en
xcrun simctl spawn "$SIMULATOR_UDID" defaults write -g AppleLocale -string en_US
