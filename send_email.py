#!/usr/bin/env python3
"""
Trivy Security Scan Email Notification
Sends formatted email alerts for container vulnerability scans
"""

import sys
import os
from datetime import datetime
from smtplib import SMTP
from email.mime.multipart import MIMEMultipart
from email.mime.text import MIMEText

# Email configuration - set these as environment variables
# You can add them to ~/.bashrc or create a .env file
SMTP_SERVER = os.getenv('TRIVY_SMTP_SERVER', 'smtp.gmail.com')
SMTP_PORT = int(os.getenv('TRIVY_SMTP_PORT', '587'))
SMTP_USER = os.getenv('TRIVY_SMTP_USER', '')  # Your email
SMTP_PASS = os.getenv('TRIVY_SMTP_PASS', '')  # Your app password
EMAIL_FROM = os.getenv('TRIVY_EMAIL_FROM', SMTP_USER)
EMAIL_TO = os.getenv('TRIVY_EMAIL_TO', '')     # Recipient email

def send_scan_report(report_file, critical, high, medium):
    """
    Send Trivy scan report via email
    
    Args:
        report_file: Path to the scan report file
        critical: Number of critical vulnerabilities
        high: Number of high vulnerabilities
        medium: Number of medium vulnerabilities
    """
    
    # Validate configuration
    if not SMTP_USER or not SMTP_PASS or not EMAIL_TO:
        print("Error: Email not configured!")
        print("Set environment variables:")
        print("  export TRIVY_SMTP_USER='your-email@gmail.com'")
        print("  export TRIVY_SMTP_PASS='your-app-password'")
        print("  export TRIVY_EMAIL_TO='recipient@example.com'")
        sys.exit(1)
    
    # Read report file
    try:
        with open(report_file, 'r') as f:
            report_content = f.read()
    except FileNotFoundError:
        print(f"Error: Report file not found: {report_file}")
        sys.exit(1)
    
    # Determine alert level
    if critical > 0:
        alert_level = "🚨 CRITICAL"
        alert_color = "#d32f2f"
    elif high > 0:
        alert_level = "⚠️ HIGH"
        alert_color = "#f57c00"
    elif medium > 0:
        alert_level = "ℹ️ MEDIUM"
        alert_color = "#fbc02d"
    else:
        alert_level = "✅ CLEAN"
        alert_color = "#388e3c"
    
    # Create email
    msg = MIMEMultipart('alternative')
    msg['Subject'] = f"Trivy Security Scan - {alert_level}"
    msg['From'] = EMAIL_FROM
    msg['To'] = EMAIL_TO
    msg['Date'] = datetime.now().strftime('%a, %d %b %Y %H:%M:%S %z')
    
    # Create HTML body
    html_body = f"""
    <html>
    <head>
        <style>
            body {{ font-family: Arial, sans-serif; margin: 20px; }}
            .header {{ background-color: {alert_color}; color: white; padding: 20px; border-radius: 5px; }}
            .summary {{ background-color: #f5f5f5; padding: 15px; margin: 20px 0; border-radius: 5px; }}
            .stats {{ display: flex; gap: 20px; margin: 10px 0; }}
            .stat {{ padding: 10px; border-radius: 5px; flex: 1; text-align: center; }}
            .critical {{ background-color: #ffebee; color: #c62828; }}
            .high {{ background-color: #fff3e0; color: #e65100; }}
            .medium {{ background-color: #fffde7; color: #f57f17; }}
            .report {{ background-color: #fafafa; padding: 15px; border-left: 4px solid #333; 
                      font-family: monospace; white-space: pre-wrap; font-size: 12px; 
                      overflow-x: auto; }}
            .footer {{ color: #666; font-size: 12px; margin-top: 20px; padding-top: 20px; 
                      border-top: 1px solid #ddd; }}
        </style>
    </head>
    <body>
        <div class="header">
            <h1>{alert_level} Trivy Security Scan</h1>
            <p>Scan completed: {datetime.now().strftime('%Y-%m-%d %H:%M:%S')}</p>
            <p>Host: {os.uname().nodename}</p>
        </div>
        
        <div class="summary">
            <h2>Vulnerability Summary</h2>
            <div class="stats">
                <div class="stat critical">
                    <h3>{critical}</h3>
                    <p>CRITICAL</p>
                </div>
                <div class="stat high">
                    <h3>{high}</h3>
                    <p>HIGH</p>
                </div>
                <div class="stat medium">
                    <h3>{medium}</h3>
                    <p>MEDIUM</p>
                </div>
            </div>
        </div>
        
        <h2>Full Report</h2>
        <div class="report">{report_content}</div>
        
        <div class="footer">
            <p>This is an automated message from your Raspberry Pi security scanner.</p>
            <p>Report file: {report_file}</p>
        </div>
    </body>
    </html>
    """
    
    # Attach HTML body
    msg.attach(MIMEText(html_body, 'html'))
    
    # Send email
    try:
        with SMTP(SMTP_SERVER, SMTP_PORT) as server:
            server.starttls()
            server.login(SMTP_USER, SMTP_PASS)
            server.send_message(msg)
        print(f"✓ Email sent to {EMAIL_TO}")
        return True
    except Exception as e:
        print(f"✗ Failed to send email: {e}")
        return False

if __name__ == "__main__":
    if len(sys.argv) != 5:
        print("Usage: send_email.py <report_file> <critical> <high> <medium>")
        sys.exit(1)
    
    report_file = sys.argv[1]
    critical = int(sys.argv[2])
    high = int(sys.argv[3])
    medium = int(sys.argv[4])
    
    send_scan_report(report_file, critical, high, medium)
