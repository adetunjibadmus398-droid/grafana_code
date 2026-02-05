# Autheo Web — Route 53 DNS Migration Guide

**Domain:** autheo.com  
**Current DNS Provider:** DigitalOcean  
**Target DNS Provider:** AWS Route 53  
**Date:** February 5, 2026

---

## Overview

This guide documents how to migrate DNS management from DigitalOcean to AWS Route 53. Route 53 supports ALIAS records at the root domain, which automatically track Application Load Balancer IP changes without manual intervention.

**Why Route 53:**
- ALIAS records automatically track ALB IP changes
- Already using AWS infrastructure
- No additional cost for ALB integration
- Native AWS integration

**Important:** This approach requires migrating ALL DNS records (including all subdomains) from DigitalOcean to Route 53.

---

## Prerequisites

- AWS CLI installed and configured
- Appropriate AWS IAM permissions for Route 53
- List of all current DNS records from DigitalOcean
- Maintenance window scheduled (low-traffic period)

---

## Current Infrastructure

| Component | Value |
|-----------|-------|
| Domain | autheo.com |
| Current Registrar | DigitalOcean |
| Current DNS | DigitalOcean |
| ALB Name | ll-prod-autheo-web-alb |
| ALB DNS | ll-prod-autheo-web-alb-393810859.us-east-1.elb.amazonaws.com |
| ALB Region | us-east-1 |
| ALB ARN | arn:aws:elasticloadbalancing:us-east-1:134857759015:loadbalancer/app/ll-prod-autheo-web-alb/ee6bd88a13ff8e26 |

---

## Step 1 — Export Current DNS Records

Before making any changes, export all existing DNS records from DigitalOcean.

### Using doctl CLI

```bash
# Install doctl if not already installed
# https://docs.digitalocean.com/reference/doctl/how-to/install/

# Authenticate
doctl auth init

# Export all records
doctl compute domain-record list autheo.com --format Type,Name,Data,TTL --no-header > do-dns-backup.txt
```

### Using Control Panel

1. Go to **DigitalOcean Control Panel → Networking → Domains**
2. Click on **autheo.com**
3. Manually document all records (screenshot or spreadsheet)

**Save this backup.** You'll need it for:
- Recreating records in Route 53
- Rollback if needed

---

## Step 2 — Create Route 53 Hosted Zone

```powershell
aws route53 create-hosted-zone --name autheo.com --caller-reference autheo-$(Get-Date -Format yyyyMMddHHmmss)
```

**Output Example:**
```json
{
    "Location": "https://route53.amazonaws.com/2013-04-01/hostedzone/Z1018166303HR1F3HVH7Y",
    "HostedZone": {
        "Id": "/hostedzone/Z1018166303HR1F3HVH7Y",
        "Name": "autheo.com.",
        "CallerReference": "autheo-20260204210046",
        "Config": {
            "PrivateZone": false
        },
        "ResourceRecordSetCount": 2
    },
    "ChangeInfo": {
        "Id": "/change/C0581542219YCRMV9OP65",
        "Status": "PENDING",
        "SubmittedAt": "2026-02-05T02:00:48.742000+00:00"
    },
    "DelegationSet": {
        "NameServers": [
            "ns-719.awsdns-25.net",
            "ns-503.awsdns-62.com",
            "ns-1451.awsdns-53.org",
            "ns-1610.awsdns-09.co.uk"
        ]
    }
}
```

**Save these values:**
- Hosted Zone ID: `Z1018166303HR1F3HVH7Y`
- Nameservers (all 4) — you'll update these in DigitalOcean later

---

## Step 3 — Create DNS Records in Route 53

### Create www CNAME Record

```powershell
aws route53 change-resource-record-sets --hosted-zone-id Z1018166303HR1F3HVH7Y --change-batch '{\"Changes\":[{\"Action\":\"CREATE\",\"ResourceRecordSet\":{\"Name\":\"www.autheo.com\",\"Type\":\"CNAME\",\"TTL\":300,\"ResourceRecords\":[{\"Value\":\"ll-prod-autheo-web-alb-393810859.us-east-1.elb.amazonaws.com\"}]}}]}'
```

**Expected Output:**
```json
{
    "ChangeInfo": {
        "Id": "/change/C0098623INJLZKL2QFLC",
        "Status": "PENDING",
        "SubmittedAt": "2026-02-05T02:01:48.331000+00:00"
    }
}
```

### Create Root ALIAS Record (Auto-Tracks ALB IPs)

**This is the key benefit of Route 53.** ALIAS records automatically follow ALB IP changes.

```powershell
aws route53 change-resource-record-sets --hosted-zone-id Z1018166303HR1F3HVH7Y --change-batch '{\"Changes\":[{\"Action\":\"CREATE\",\"ResourceRecordSet\":{\"Name\":\"autheo.com\",\"Type\":\"A\",\"AliasTarget\":{\"HostedZoneId\":\"Z35SXDOTRQ7X7K\",\"DNSName\":\"ll-prod-autheo-web-alb-393810859.us-east-1.elb.amazonaws.com\",\"EvaluateTargetHealth\":true}}}]}'
```

**Note:** `Z35SXDOTRQ7X7K` is the hosted zone ID for ALBs in us-east-1. This is an AWS constant.

**Expected Output:**
```json
{
    "ChangeInfo": {
        "Id": "/change/C02295743BKEYTEZDHAW6",
        "Status": "PENDING",
        "SubmittedAt": "2026-02-05T02:01:58.386000+00:00"
    }
}
```

### Create Additional Records (If Any)

For each subdomain or other record type from your DigitalOcean backup, create equivalent Route 53 records.

**A Record Example:**
```powershell
aws route53 change-resource-record-sets --hosted-zone-id Z1018166303HR1F3HVH7Y --change-batch '{\"Changes\":[{\"Action\":\"CREATE\",\"ResourceRecordSet\":{\"Name\":\"api.autheo.com\",\"Type\":\"A\",\"TTL\":300,\"ResourceRecords\":[{\"Value\":\"1.2.3.4\"}]}}]}'
```

**CNAME Example:**
```powershell
aws route53 change-resource-record-sets --hosted-zone-id Z1018166303HR1F3HVH7Y --change-batch '{\"Changes\":[{\"Action\":\"CREATE\",\"ResourceRecordSet\":{\"Name\":\"staging.autheo.com\",\"Type\":\"CNAME\",\"TTL\":300,\"ResourceRecords\":[{\"Value\":\"staging-alb.us-east-1.elb.amazonaws.com\"}]}}]}'
```

**MX Record Example:**
```powershell
aws route53 change-resource-record-sets --hosted-zone-id Z1018166303HR1F3HVH7Y --change-batch '{\"Changes\":[{\"Action\":\"CREATE\",\"ResourceRecordSet\":{\"Name\":\"autheo.com\",\"Type\":\"MX\",\"TTL\":3600,\"ResourceRecords\":[{\"Value\":\"10 mail.autheo.com\"}]}}]}'
```

**TXT Record Example:**
```powershell
aws route53 change-resource-record-sets --hosted-zone-id Z1018166303HR1F3HVH7Y --change-batch '{\"Changes\":[{\"Action\":\"CREATE\",\"ResourceRecordSet\":{\"Name\":\"autheo.com\",\"Type\":\"TXT\",\"TTL\":300,\"ResourceRecords\":[{\"Value\":\"\\\"v=spf1 include:_spf.google.com ~all\\\"\"}]}}]}'
```

---

## Step 4 — Verify Records in Route 53

```powershell
# List all records
aws route53 list-resource-record-sets --hosted-zone-id Z1018166303HR1F3HVH7Y --output table

# Or get just the names and types
aws route53 list-resource-record-sets --hosted-zone-id Z1018166303HR1F3HVH7Y --query "ResourceRecordSets[*].[Name,Type]" --output table
```

Compare this output against your DigitalOcean backup. Every record from DO should have an equivalent in Route 53.

---

## Step 5 — Update Nameservers in DigitalOcean

**WARNING:** Once you complete this step, DNS queries will start hitting Route 53. Propagation takes 5–10 minutes but can take up to 24 hours globally.

### Via DigitalOcean Control Panel

1. Go to **DigitalOcean Control Panel → Networking → Domains**
2. Click on **autheo.com**
3. Find the **Nameservers** section (usually near the top)
4. Click **Edit** or **Customize**
5. Replace the existing DigitalOcean nameservers with these Route 53 nameservers:
   ```
   ns-719.awsdns-25.net
   ns-503.awsdns-62.com
   ns-1451.awsdns-53.org
   ns-1610.awsdns-09.co.uk
   ```
6. Click **Save** or **Update**

### Via doctl CLI

```bash
# DigitalOcean doesn't support nameserver changes via doctl
# This must be done through the control panel or API
```

---

## Step 6 — Monitor Propagation

DNS propagation can take anywhere from 5 minutes to 24 hours depending on resolver caching and TTLs.

### Check Nameserver Propagation

```powershell
# Check which nameservers are being returned
nslookup -type=NS autheo.com

# Check from multiple public DNS servers
nslookup -type=NS autheo.com 8.8.8.8    # Google
nslookup -type=NS autheo.com 1.1.1.1    # Cloudflare
nslookup -type=NS autheo.com 208.67.222.222  # OpenDNS
```

Once these return your Route 53 nameservers, the migration is propagating.

### Check DNS Resolution

```powershell
# Check A record resolution
Resolve-DnsName autheo.com -Type A -Server 8.8.8.8
Resolve-DnsName www.autheo.com -Server 8.8.8.8

# Verify IPs match your ALB
nslookup ll-prod-autheo-web-alb-393810859.us-east-1.elb.amazonaws.com
```

### Test Site Accessibility

```powershell
# Test HTTP/HTTPS
Invoke-WebRequest -Uri https://autheo.com -Method Head
Invoke-WebRequest -Uri https://www.autheo.com -Method Head

# Or in browser (use incognito to avoid cache)
# https://autheo.com
# https://www.autheo.com
```

---

## Step 7 — Post-Migration Verification

### Verify All Subdomains

Test every subdomain that was in your original DigitalOcean backup:

```powershell
nslookup subdomain.autheo.com
Invoke-WebRequest -Uri https://subdomain.autheo.com -Method Head
```

### Monitor for Issues

- Check application logs for any unexpected errors
- Monitor email delivery if you have MX records
- Test any API endpoints or services using subdomains
- Verify SSL certificates are working correctly

### Increase TTLs (After 24-48 Hours)

Once everything is stable for 24-48 hours, increase TTLs from 300 to 3600 to reduce DNS query load:

```powershell
# Update www CNAME TTL
aws route53 change-resource-record-sets --hosted-zone-id Z1018166303HR1F3HVH7Y --change-batch '{\"Changes\":[{\"Action\":\"UPSERT\",\"ResourceRecordSet\":{\"Name\":\"www.autheo.com\",\"Type\":\"CNAME\",\"TTL\":3600,\"ResourceRecords\":[{\"Value\":\"ll-prod-autheo-web-alb-393810859.us-east-1.elb.amazonaws.com\"}]}}]}'
```

**Note:** Root ALIAS records don't have a TTL — AWS manages it automatically (typically 60 seconds).

---

## Rollback Procedure

If you need to revert back to DigitalOcean DNS:

### Step 1 — Update Nameservers Back to DigitalOcean

1. Go to **DigitalOcean Control Panel → Networking → Domains → autheo.com**
2. Click **Nameservers → Edit**
3. Restore the original DigitalOcean nameservers (typically):
   ```
   ns1.digitalocean.com
   ns2.digitalocean.com
   ns3.digitalocean.com
   ```
4. Save changes

### Step 2 — Verify Rollback

```powershell
# Check nameservers
nslookup -type=NS autheo.com

# Once they show DO nameservers, test resolution
Resolve-DnsName autheo.com
Invoke-WebRequest -Uri https://autheo.com -Method Head
```

Propagation takes the same 5 minutes to 24 hours as the forward migration.

---

## Management Commands

### List All Records

```powershell
aws route53 list-resource-record-sets --hosted-zone-id Z1018166303HR1F3HVH7Y
```

### Update a Record

```powershell
# Use UPSERT action to update or create
aws route53 change-resource-record-sets --hosted-zone-id Z1018166303HR1F3HVH7Y --change-batch '{\"Changes\":[{\"Action\":\"UPSERT\",\"ResourceRecordSet\":{\"Name\":\"www.autheo.com\",\"Type\":\"CNAME\",\"TTL\":300,\"ResourceRecords\":[{\"Value\":\"new-target.example.com\"}]}}]}'
```

### Delete a Record

```powershell
aws route53 change-resource-record-sets --hosted-zone-id Z1018166303HR1F3HVH7Y --change-batch '{\"Changes\":[{\"Action\":\"DELETE\",\"ResourceRecordSet\":{\"Name\":\"old.autheo.com\",\"Type\":\"A\",\"TTL\":300,\"ResourceRecords\":[{\"Value\":\"1.2.3.4\"}]}}]}'
```

### Check Change Status

```powershell
aws route53 get-change --id /change/C0581542219YCRMV9OP65
```

### Delete Hosted Zone (Cleanup if Rolling Back Permanently)

**WARNING:** This deletes all records. Only do this if fully reverting to DO.

```powershell
# First delete all non-default records (NS and SOA can't be deleted)
# Then delete the zone
aws route53 delete-hosted-zone --id Z1018166303HR1F3HVH7Y
```

---

## Cost

**Route 53 Pricing:**
- Hosted Zone: **$0.50/month** per zone
- Standard Queries: **$0.40 per million queries** (first 1 billion)
- Alias Queries to AWS Resources: **FREE**

**Example Monthly Cost:**
- 1 hosted zone: $0.50
- 10 million queries: $4.00
- **Total: ~$4.50/month**

ALB health checks and queries to ALIAS records are free.

---

## Benefits of Route 53

✅ **ALIAS records automatically track ALB IP changes** — no manual updates  
✅ **Native AWS integration** — seamless with existing infrastructure  
✅ **No ALB IP change monitoring needed** — AWS handles it  
✅ **Free queries to AWS resources** — ALIAS queries don't count  
✅ **Health checks on ALIAS targets** — automatic failover if ALB unhealthy  
✅ **Low cost** — ~$4.50/month for typical usage  
✅ **Programmable** — full API and CloudFormation support

---

## Disadvantages / Risks

❌ **Requires migrating ALL DNS records** — includes all subdomains  
❌ **Risk of missing records** — must have complete inventory  
❌ **Propagation delay** — 5 min to 24 hours for global propagation  
❌ **Learning curve** — if team unfamiliar with Route 53  
❌ **Vendor lock-in** — ALIAS records are AWS-specific

---

## Key Files

| File | Location | Purpose |
|------|----------|---------|
| DNS Backup | do-dns-backup.txt | Full DigitalOcean record export |
| Hosted Zone ID | Z1018166303HR1F3HVH7Y | Route 53 zone identifier |
| Nameservers | (see Step 5) | Route 53 NS delegation |

---

## Timeline

| Phase | Duration | Action |
|-------|----------|--------|
| Preparation | 30 min | Export DO records, create R53 zone |
| Record Creation | 30–60 min | Recreate all DNS records in R53 |
| Verification | 15 min | Verify records before nameserver change |
| Nameserver Update | 2 min | Update NS in DigitalOcean |
| Propagation | 5 min – 24 hours | Wait for DNS propagation |
| Monitoring | 24–48 hours | Verify all services working |
| **Total Active Work** | **~2 hours** | Hands-on configuration time |

---

## Support Resources

- **Route 53 Documentation:** https://docs.aws.amazon.com/route53/
- **AWS CLI Route 53 Reference:** https://awscli.amazonaws.com/v2/documentation/api/latest/reference/route53/index.html
- **AWS Support:** Via AWS Console
- **DigitalOcean Support:** https://www.digitalocean.com/support/

---

## Conclusion

Route 53 provides the most seamless solution for ALB DNS management with automatic IP tracking via ALIAS records. However, it requires a full DNS migration from DigitalOcean, which carries risk if all records aren't properly migrated.

**Status:** NOT IMPLEMENTED — Global Accelerator chosen instead to avoid subdomain migration complexity.
