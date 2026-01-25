#!/bin/bash
# Fix ClamAV clamd@scan.service failure
# Run this on instances where clamd@scan.service is failing

echo "=== Fixing ClamAV clamd@scan.service ==="

# Create socket directory
echo "Creating socket directory..."
mkdir -p /var/run/clamd.scan
chown clamscan:clamscan /var/run/clamd.scan

# Create proper configuration
echo "Creating /etc/clamd.d/scan.conf..."
cat > /etc/clamd.d/scan.conf << 'CLAMDCONF'
# ClamAV configuration for scan instance
LogFile /var/log/clamav/clamd.log
LogFileMaxSize 2M
LogTime yes
LogSyslog yes
PidFile /var/run/clamd.scan/clamd.pid
TemporaryDirectory /var/tmp
DatabaseDirectory /var/lib/clamav
LocalSocket /var/run/clamd.scan/clamd.sock
TCPSocket 3310
TCPAddr 127.0.0.1
MaxConnectionQueueLength 15
MaxThreads 12
ReadTimeout 180
User clamscan
CLAMDCONF

# Create log directory and set permissions
echo "Setting up logging..."
mkdir -p /var/log/clamav
chown clamscan:clamscan /var/log/clamav
touch /var/log/clamav/clamd.log
chown clamscan:clamscan /var/log/clamav/clamd.log

# Verify virus definitions exist
echo "Checking virus definitions..."
if [ ! -f /var/lib/clamav/daily.cvd ]; then
    echo "Downloading virus definitions..."
    freshclam
fi

# Start the service
echo "Starting clamd@scan.service..."
systemctl daemon-reload
systemctl enable clamd@scan
systemctl start clamd@scan

# Check status
echo ""
echo "=== Service Status ==="
systemctl status clamd@scan --no-pager

# Verify it's running
if systemctl is-active --quiet clamd@scan; then
    echo ""
    echo "✅ SUCCESS: clamd@scan.service is running!"
else
    echo ""
    echo "❌ FAILED: Service still not running. Check logs:"
    echo "   journalctl -xeu clamd@scan.service"
fi
