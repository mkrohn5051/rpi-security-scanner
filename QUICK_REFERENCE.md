# Trivy Quick Reference

## Common Commands

### Scan Running Containers
```bash
# Scan all containers (using our script)
./scan_containers.sh

# Scan specific container by name
trivy image $(docker inspect --format='{{.Config.Image}}' frigate)

# Scan with specific severity
trivy image --severity CRITICAL,HIGH ghcr.io/blakeblackshear/frigate:stable
```

### Scan Docker Images
```bash
# Scan image before running it
trivy image nginx:latest

# Scan local image
trivy image my-custom-image:v1.0

# Ignore unfixed vulnerabilities
trivy image --ignore-unfixed nginx:latest
```

### Scan Filesystems
```bash
# Scan current directory
trivy fs .

# Scan Python project
trivy fs --security-checks vuln /path/to/python/project

# Scan specific directory
trivy fs /home/mk5051/scripts
```

### Output Formats
```bash
# JSON output
trivy image --format json nginx:latest > scan.json

# Table format (default)
trivy image nginx:latest

# Template output
trivy image --format template --template "@contrib/html.tpl" nginx:latest > report.html
```

### Database Management
```bash
# Update vulnerability database
trivy image --download-db-only

# Skip database update (use cached)
trivy image --skip-update nginx:latest

# Clear cache
trivy image --clear-cache
```

### Filtering Results
```bash
# Only show CRITICAL and HIGH
trivy image --severity CRITICAL,HIGH nginx:latest

# Ignore specific CVEs
trivy image --ignore-policy .trivyignore nginx:latest

# Only show vulnerabilities with fixes available
trivy image --ignore-unfixed nginx:latest
```

## Your Current Setup

### Containers to Monitor
Based on your Docker setup:
- `frigate` - Camera system
- `dozzle` - Log viewer
- `vikunja-setup-vikunja-1` - Goal tracking frontend
- `vikunja-setup-db-1` - PostgreSQL database

### Quick Health Check
```bash
# Get summary of all containers
for container in frigate dozzle vikunja-setup-vikunja-1 vikunja-setup-db-1; do
    echo "=== $container ==="
    image=$(docker inspect --format='{{.Config.Image}}' "$container")
    trivy image --severity CRITICAL,HIGH --quiet "$image" | head -n 20
    echo ""
done
```

## Creating a .trivyignore File

Sometimes you want to ignore specific CVEs (e.g., false positives or accepted risks):
```bash
# Create .trivyignore in your project root
cat > .trivyignore <<EOF
# Ignore this CVE because we've mitigated it via firewall rules
CVE-2024-1234

# PostgreSQL CVE that doesn't affect our use case
CVE-2024-5678

# Known issue in base image, waiting for upstream fix
CVE-2024-9012
EOF

# Use it in scans
trivy image --ignore-policy .trivyignore postgres:latest
```

## Interpreting Results

### Priority Action Items
1. **CRITICAL** vulnerabilities in internet-facing services (WireGuard, Frigate)
2. **HIGH** vulnerabilities with exploits available
3. **MEDIUM** vulnerabilities in containers with sensitive data (PostgreSQL)

### Example Decision Tree
```
CVE Found → Is it CRITICAL/HIGH?
    ↓ Yes
    → Is the vulnerable code path used in your deployment?
        ↓ Yes
        → Is a fix available?
            ↓ Yes → UPDATE IMMEDIATELY
            ↓ No  → Implement workaround or accept risk
    ↓ No (MEDIUM/LOW)
    → Add to backlog, fix during next maintenance window
```

## Automation Tips

### Daily Scan Script
```bash
#!/bin/bash
# Quick daily check for CRITICAL only
trivy image --severity CRITICAL $(docker ps --format "{{.Image}}") 2>&1 | \
  grep -A 5 "CRITICAL" | \
  mail -s "Critical CVEs Found!" your-email@example.com
```

### Pre-Pull Scan
```bash
# Scan before pulling new image
function docker_pull_safe() {
    image=$1
    trivy image --severity CRITICAL,HIGH "$image"
    read -p "Pull this image? (y/n) " -n 1 -r
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        docker pull "$image"
    fi
}

docker_pull_safe nginx:latest
```

### Integration with Docker Compose
```yaml
# Add to your docker-compose.yml
services:
  trivy-scanner:
    image: aquasec/trivy:latest
    volumes:
      - /var/run/docker.sock:/var/run/docker.sock
      - ./trivy-reports:/reports
    command: image --format json --output /reports/scan.json your-image:tag
```

## Useful Links

- Trivy GitHub: https://github.com/aquasecurity/trivy
- CVE Search: https://cve.mitre.org/
- NVD Database: https://nvd.nist.gov/
- Docker Security: https://docs.docker.com/engine/security/

## Pro Tips

1. **Update images regularly** - Even if Trivy shows no CVEs, new ones are discovered daily
2. **Scan before production** - Make it part of your deployment checklist
3. **Don't ignore LOW severity** - They can chain together into bigger exploits
4. **Keep Trivy updated** - New vulnerability databases released constantly
5. **Document accepted risks** - If you can't fix a CVE, document why it's acceptable

## Getting Help
```bash
# Full help
trivy --help

# Command-specific help
trivy image --help

# Check version
trivy version

# Verbose output for debugging
trivy image --debug nginx:latest
```

## Report Analysis

### View Latest Scan
```bash
cat ~/trivy-reports/latest_summary.txt
```

### Find Recent Reports
```bash
ls -lt ~/trivy-reports/ | head -10
```

### Search for Specific CVE
```bash
grep -r "CVE-2024-1234" ~/trivy-reports/
```

### Count Total Vulnerabilities
```bash
grep -h "CRITICAL\|HIGH\|MEDIUM" ~/trivy-reports/latest_summary.txt
```

## Cron Management

### View Current Cron Jobs
```bash
crontab -l
```

### Edit Cron Jobs
```bash
crontab -e
```

### View Cron Logs
```bash
cat ~/trivy-reports/cron.log
grep CRON /var/log/syslog | tail -20
```

### Test Cron Job Manually
```bash
# Run the exact command cron would run
cd ~/rpi-security-scanner && ./scan_containers.sh >> ~/trivy-reports/cron.log 2>&1
```

## Email Testing

### Test Email Configuration
```bash
# Check environment variables
echo $TRIVY_SMTP_USER
echo $TRIVY_EMAIL_TO

# Send test email
python3 ~/rpi-security-scanner/send_email.py \
    ~/trivy-reports/scan_report_latest.txt 0 0 0
```

### Debug Email Issues
```bash
# Test Python imports
python3 -c "import smtplib; from email.mime.multipart import MIMEMultipart; print('OK')"

# Test SMTP connection
python3 << EOF
import smtplib
smtp = smtplib.SMTP('smtp.gmail.com', 587)
smtp.starttls()
print('Connection successful')
smtp.quit()
EOF
```

## Performance Tips

### Speed Up Scans
```bash
# Skip database update if recently updated
trivy image --skip-db-update nginx:latest

# Scan only OS packages (skip language-specific)
trivy image --scanners vuln nginx:latest

# Limit severity checks
trivy image --severity CRITICAL nginx:latest
```

### Reduce Disk Usage
```bash
# Clean old reports
find ~/trivy-reports -name "*.txt" -mtime +7 -delete

# Clear Trivy cache
trivy image --clear-cache

# Remove old database
rm -rf ~/.cache/trivy/
```
