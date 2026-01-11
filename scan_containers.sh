#!/bin/bash
# Trivy Container Security Scanner
# Scans all running Docker containers and generates a report

set -e

# Configuration
REPORT_DIR="$HOME/trivy-reports"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
REPORT_FILE="$REPORT_DIR/scan_report_$TIMESTAMP.txt"
SUMMARY_FILE="$REPORT_DIR/latest_summary.txt"

# Email configuration (we'll integrate with your Python script)
SEND_EMAIL=true  # Set to true after we configure Python email integration
EMAIL_SCRIPT="$HOME/rpi-security-scanner/send_email.py"  # We'll create this next

# Severity levels to report (CRITICAL, HIGH, MEDIUM, LOW, UNKNOWN)
MIN_SEVERITY="MEDIUM"

# Create report directory if it doesn't exist
mkdir -p "$REPORT_DIR"

# Initialize report
echo "=====================================" > "$REPORT_FILE"
echo "Trivy Security Scan Report" >> "$REPORT_FILE"
echo "Scan Date: $(date)" >> "$REPORT_FILE"
echo "Host: $(hostname)" >> "$REPORT_FILE"
echo "=====================================" >> "$REPORT_FILE"
echo "" >> "$REPORT_FILE"

# Initialize counters
TOTAL_CONTAINERS=0
TOTAL_CRITICAL=0
TOTAL_HIGH=0
TOTAL_MEDIUM=0
TOTAL_LOW=0

# Get list of running containers
echo "Scanning running Docker containers..." | tee -a "$REPORT_FILE"
echo "" >> "$REPORT_FILE"

CONTAINERS=$(docker ps --format "{{.Names}}")

if [ -z "$CONTAINERS" ]; then
    echo "No running containers found." | tee -a "$REPORT_FILE"
    exit 0
fi

# Scan each container
for CONTAINER in $CONTAINERS; do
    TOTAL_CONTAINERS=$((TOTAL_CONTAINERS + 1))
    
    echo "----------------------------------------" >> "$REPORT_FILE"
    echo "Container: $CONTAINER" >> "$REPORT_FILE"
    echo "----------------------------------------" >> "$REPORT_FILE"
    
    # Get container image
    IMAGE=$(docker inspect --format='{{.Config.Image}}' "$CONTAINER")
    echo "Image: $IMAGE" >> "$REPORT_FILE"
    echo "" >> "$REPORT_FILE"
    
    # Run Trivy scan
    echo "Scanning $CONTAINER..."
    SCAN_OUTPUT=$(mktemp)
    
    trivy image \
        --severity "$MIN_SEVERITY,CRITICAL,HIGH" \
        --quiet \
        "$IMAGE" > "$SCAN_OUTPUT" 2>&1 || true
    
    # Count vulnerabilities
    CRITICAL=$(grep -c "CRITICAL" "$SCAN_OUTPUT" || true)
    HIGH=$(grep -c "HIGH" "$SCAN_OUTPUT" || true)
    MEDIUM=$(grep -c "MEDIUM" "$SCAN_OUTPUT" || true)
    LOW=$(grep -c "LOW" "$SCAN_OUTPUT" || true)
    
    TOTAL_CRITICAL=$((TOTAL_CRITICAL + CRITICAL))
    TOTAL_HIGH=$((TOTAL_HIGH + HIGH))
    TOTAL_MEDIUM=$((TOTAL_MEDIUM + MEDIUM))
    TOTAL_LOW=$((TOTAL_LOW + LOW))
    
    # Add vulnerability counts to report
    echo "Vulnerability Summary:" >> "$REPORT_FILE"
    echo "  CRITICAL: $CRITICAL" >> "$REPORT_FILE"
    echo "  HIGH: $HIGH" >> "$REPORT_FILE"
    echo "  MEDIUM: $MEDIUM" >> "$REPORT_FILE"
    echo "" >> "$REPORT_FILE"
    
    # Add detailed scan results
    if [ -s "$SCAN_OUTPUT" ]; then
        cat "$SCAN_OUTPUT" >> "$REPORT_FILE"
    else
        echo "No vulnerabilities found at $MIN_SEVERITY level or above." >> "$REPORT_FILE"
    fi
    
    echo "" >> "$REPORT_FILE"
    rm -f "$SCAN_OUTPUT"
done

# Generate summary
echo "=====================================" >> "$REPORT_FILE"
echo "SCAN SUMMARY" >> "$REPORT_FILE"
echo "=====================================" >> "$REPORT_FILE"
echo "Containers Scanned: $TOTAL_CONTAINERS" >> "$REPORT_FILE"
echo "Total Vulnerabilities Found:" >> "$REPORT_FILE"
echo "  CRITICAL: $TOTAL_CRITICAL" >> "$REPORT_FILE"
echo "  HIGH: $TOTAL_HIGH" >> "$REPORT_FILE"
echo "  MEDIUM: $TOTAL_MEDIUM" >> "$REPORT_FILE"
echo "" >> "$REPORT_FILE"
echo "Report saved to: $REPORT_FILE" >> "$REPORT_FILE"
echo "=====================================" >> "$REPORT_FILE"

# Save summary to latest_summary.txt for quick reference
cat > "$SUMMARY_FILE" <<EOF
Last Scan: $(date)
Containers: $TOTAL_CONTAINERS
Critical: $TOTAL_CRITICAL
High: $TOTAL_HIGH
Medium: $TOTAL_MEDIUM
Report: $REPORT_FILE
EOF

# Display summary
echo ""
echo "======================================"
echo "Scan Complete!"
echo "======================================"
echo "Containers Scanned: $TOTAL_CONTAINERS"
echo "Vulnerabilities Found:"
echo "  CRITICAL: $TOTAL_CRITICAL"
echo "  HIGH: $TOTAL_HIGH"
echo "  MEDIUM: $TOTAL_MEDIUM"
echo ""
echo "Full report: $REPORT_FILE"
echo "======================================"

# Send email if configured
if [ "$SEND_EMAIL" = true ] && [ -f "$EMAIL_SCRIPT" ]; then
    echo ""
    echo "Sending email notification..."
    python3 "$EMAIL_SCRIPT" "$REPORT_FILE" "$TOTAL_CRITICAL" "$TOTAL_HIGH" "$TOTAL_MEDIUM"
fi

# Cleanup old reports (keep last 30 days)
find "$REPORT_DIR" -name "scan_report_*.txt" -mtime +30 -delete 2>/dev/null || true

echo ""
