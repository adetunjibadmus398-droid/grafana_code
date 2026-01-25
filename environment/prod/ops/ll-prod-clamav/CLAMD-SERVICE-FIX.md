# ClamAV clamd@scan.service Failure - Fix Guide

## 🔴 Problem

```
× clamd@scan.service - clamd scanner (scan) daemon
   Active: failed (Result: exit-code)
   Process: ExecStart=/usr/sbin/clamd -c /etc/clamd.d/scan.conf (code=exited, status=1/FAILURE)
```

**Error:** `Job for clamd@scan.service failed because the control process exited with error code.`

---

## 🎯 Root Cause

The `/etc/clamd.d/scan.conf` file was **not created** or is **incomplete**.

The service can't start without a proper configuration file.

---

## ✅ Quick Fix (Manual - For Existing Instances)

### Option 1: Run Fix Script (Easiest)

```bash
# SSH to instance
ssh ec2-user@INSTANCE_IP

# Download and run fix script
sudo bash -c 'cat > /tmp/fix-clamd.sh << "FIXEOF"
#!/bin/bash
mkdir -p /var/run/clamd.scan
chown clamscan:clamscan /var/run/clamd.scan

cat > /etc/clamd.d/scan.conf << "CLAMDCONF"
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

mkdir -p /var/log/clamav
chown clamscan:clamscan /var/log/clamav
touch /var/log/clamav/clamd.log
chown clamscan:clamscan /var/log/clamav/clamd.log

systemctl daemon-reload
systemctl enable clamd@scan
systemctl start clamd@scan
systemctl status clamd@scan --no-pager
FIXEOF
chmod +x /tmp/fix-clamd.sh
/tmp/fix-clamd.sh'
```

---

### Option 2: Manual Steps

```bash
# SSH to instance
ssh ec2-user@INSTANCE_IP

# 1. Create socket directory
sudo mkdir -p /var/run/clamd.scan
sudo chown clamscan:clamscan /var/run/clamd.scan

# 2. Create configuration file
sudo tee /etc/clamd.d/scan.conf > /dev/null << 'EOF'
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
EOF

# 3. Create log directory
sudo mkdir -p /var/log/clamav
sudo chown clamscan:clamscan /var/log/clamav
sudo touch /var/log/clamav/clamd.log
sudo chown clamscan:clamscan /var/log/clamav/clamd.log

# 4. Reload and start service
sudo systemctl daemon-reload
sudo systemctl enable clamd@scan
sudo systemctl start clamd@scan

# 5. Check status
sudo systemctl status clamd@scan
```

---

## ✅ Verify Fix

```bash
# Check service is running
sudo systemctl status clamd@scan

# Should show:
# Active: active (running)

# Test ClamAV scanning
sudo clamscan --version
# Should show version 1.4.3

# Test virus detection
wget https://secure.eicar.org/eicar.com
sudo clamscan eicar.com
# Should show: FOUND
rm eicar.com
```

---

## 🚀 Permanent Fix (Update Terraform)

**For new instances**, update your Terraform files:

### Files to Update

Replace these 2 files with the fixed versions:
- `ssm-clamav-document-amazonlinux.tf` ← Fixed
- `ssm-clamav-document-oracle.tf` ← Fixed

### Changes Made

Added before `systemctl start clamd@scan`:

```bash
# Create clamd configuration
mkdir -p /var/run/clamd.scan
chown clamscan:clamscan /var/run/clamd.scan

cat > /etc/clamd.d/scan.conf << 'CLAMDCONF'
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

mkdir -p /var/log/clamav
chown clamscan:clamscan /var/log/clamav
touch /var/log/clamav/clamd.log
chown clamscan:clamscan /var/log/clamav/clamd.log
```

---

## 🔍 Troubleshooting

### Still failing after fix?

#### Check 1: Verify config file exists

```bash
sudo cat /etc/clamd.d/scan.conf
# Should show configuration
```

#### Check 2: Check virus definitions

```bash
ls -lh /var/lib/clamav/
# Should show: daily.cvd, main.cvd, bytecode.cvd

# If missing, update:
sudo freshclam
```

#### Check 3: Check permissions

```bash
ls -ld /var/run/clamd.scan
# Should show: drwxr-xr-x clamscan clamscan

ls -ld /var/log/clamav
# Should show: drwxr-xr-x clamscan clamscan
```

#### Check 4: Check detailed logs

```bash
sudo journalctl -xeu clamd@scan.service --no-pager

# Look for specific errors like:
# - "Can't open file" → permission issue
# - "Database error" → run freshclam
# - "Socket error" → check /var/run/clamd.scan/
```

#### Check 5: Test manually

```bash
# Try to start clamd manually to see errors
sudo /usr/sbin/clamd -c /etc/clamd.d/scan.conf --debug
# Shows detailed error messages
```

---

## 📋 Common Errors and Solutions

### Error: "Can't open socket"

```bash
# Fix permissions
sudo mkdir -p /var/run/clamd.scan
sudo chown clamscan:clamscan /var/run/clamd.scan
```

### Error: "Database error"

```bash
# Update virus definitions
sudo freshclam
```

### Error: "Can't open log file"

```bash
# Fix log permissions
sudo mkdir -p /var/log/clamav
sudo chown clamscan:clamscan /var/log/clamav
sudo touch /var/log/clamav/clamd.log
sudo chown clamscan:clamscan /var/log/clamav/clamd.log
```

### Error: "Configuration file not found"

```bash
# Check file exists
ls -la /etc/clamd.d/scan.conf

# If missing, create it (see fix script above)
```

---

## ✅ Expected Working State

```bash
$ sudo systemctl status clamd@scan

● clamd@scan.service - clamd scanner (scan) daemon
     Loaded: loaded (/usr/lib/systemd/system/clamd@.service; enabled; preset: disabled)
     Active: active (running) since Sun 2026-01-25 17:00:00 UTC; 5min ago
       Docs: man:clamd(8)
   Main PID: 12345 (clamd)
      Tasks: 1 (limit: 4644)
     Memory: 450.0M
        CPU: 1.234s
     CGroup: /system.slice/system-clamd.slice/clamd@scan.service
             └─12345 /usr/sbin/clamd -c /etc/clamd.d/scan.conf

Jan 25 17:00:00 ip-10-16-3-52.ec2.internal systemd[1]: Started clamd@scan.service
Jan 25 17:00:00 ip-10-16-3-52.ec2.internal clamd[12345]: Database correctly loaded
```

---

## 🎯 Summary

**Problem:** Missing `/etc/clamd.d/scan.conf` configuration file

**Quick Fix:** Run the fix script or manual steps above

**Permanent Fix:** Update Terraform files and redeploy

**Verification:** `sudo systemctl status clamd@scan` shows `active (running)`

---

## 📊 Affected Instances

**Instances installed before fix:** Need manual fix
**Instances installed after fix:** Work automatically

---

## 💡 Prevention

Always include proper configuration file creation in installation scripts.

The updated Terraform files now include:
- ✅ Socket directory creation
- ✅ Configuration file creation
- ✅ Log directory setup
- ✅ Proper permissions

---

**Fix is simple - just needs proper config file!** 🎉
