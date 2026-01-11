#!/bin/bash
# Setup Cron Job for Trivy Security Scanning
# This script configures automated weekly scans

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SCAN_SCRIPT="$SCRIPT_DIR/scan_containers.sh"

echo "======================================"
echo "Trivy Automated Scan Setup"
echo "======================================"
echo ""

# Check if scan script exists
if [ ! -f "$SCAN_SCRIPT" ]; then
    echo "Error: scan_containers.sh not found at $SCAN_SCRIPT"
    exit 1
fi

# Make scan script executable
chmod +x "$SCAN_SCRIPT"

echo "Scan script: $SCAN_SCRIPT"
echo ""
echo "Select scan frequency:"
echo "  1) Daily (at 2:00 AM)"
echo "  2) Weekly (Sunday at 2:00 AM)"
echo "  3) Monthly (1st of month at 2:00 AM)"
echo "  4) Custom schedule"
echo "  5) Cancel"
echo ""
read -p "Enter choice [1-5]: " choice

case $choice in
    1)
        CRON_SCHEDULE="0 2 * * *"
        DESCRIPTION="daily at 2:00 AM"
        ;;
    2)
        CRON_SCHEDULE="0 2 * * 0"
        DESCRIPTION="weekly on Sunday at 2:00 AM"
        ;;
    3)
        CRON_SCHEDULE="0 2 1 * *"
        DESCRIPTION="monthly on the 1st at 2:00 AM"
        ;;
    4)
        echo ""
        echo "Enter custom cron schedule (e.g., '0 2 * * *' for daily at 2 AM):"
        echo "Format: minute hour day month weekday"
        echo "Examples:"
        echo "  '0 2 * * *'     - Daily at 2:00 AM"
        echo "  '0 14 * * 1'    - Every Monday at 2:00 PM"
        echo "  '30 3 * * 0,3'  - Sunday and Wednesday at 3:30 AM"
        echo ""
        read -p "Schedule: " CRON_SCHEDULE
        DESCRIPTION="custom schedule: $CRON_SCHEDULE"
        ;;
    5)
        echo "Setup cancelled."
        exit 0
        ;;
    *)
        echo "Invalid choice. Exiting."
        exit 1
        ;;
esac

# Create cron job
CRON_JOB="$CRON_SCHEDULE $SCAN_SCRIPT >> $HOME/trivy-reports/cron.log 2>&1"

echo ""
echo "Adding cron job..."
echo "Schedule: $DESCRIPTION"
echo ""

# Check if cron job already exists
if crontab -l 2>/dev/null | grep -q "$SCAN_SCRIPT"; then
    echo "⚠️  A cron job for this script already exists."
    read -p "Replace it? (y/n) " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        echo "Setup cancelled."
        exit 0
    fi
    # Remove old job
    crontab -l | grep -v "$SCAN_SCRIPT" | crontab -
fi

# Add new cron job
(crontab -l 2>/dev/null; echo "$CRON_JOB") | crontab -

echo ""
echo "======================================"
echo "✓ Cron job installed successfully!"
echo "======================================"
echo ""
echo "Scan schedule: $DESCRIPTION"
echo "Logs will be saved to: $HOME/trivy-reports/cron.log"
echo ""
echo "To view current cron jobs:"
echo "  crontab -l"
echo ""
echo "To remove this cron job:"
echo "  crontab -e"
echo "  (then delete the line containing '$SCAN_SCRIPT')"
echo ""
echo "To run a manual scan now:"
echo "  $SCAN_SCRIPT"
echo ""
