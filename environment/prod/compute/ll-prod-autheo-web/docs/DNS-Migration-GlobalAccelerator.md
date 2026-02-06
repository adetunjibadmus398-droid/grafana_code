# Autheo Web — AWS Global Accelerator Implementation Guide

**Domain:** autheo.com  
**DNS Provider:** DigitalOcean (unchanged)  
**Solution:** AWS Global Accelerator with Static IPs  
**Date:** February 5, 2026  
**Status:** IMPLEMENTED

---

## Overview

This guide documents the implementation of AWS Global Accelerator to provide static IP addresses for the autheo.com domain. This solution avoids DNS migration complexity while solving the ALB dynamic IP problem.

**Why Global Accelerator:**
- Provides 2 static IPs that never change
- No DNS migration required — works with existing DigitalOcean setup
- No risk to existing subdomains
- Better performance via AWS anycast network
- Automatic failover if ALB becomes unhealthy

**How It Works:**
1. Global Accelerator provides 2 static anycast IPs
2. Traffic hits those IPs at AWS edge locations worldwide
3. AWS routes traffic over its private network to the ALB in us-east-1
4. ALB terminates SSL and serves the application (unchanged)

---

## Architecture

```
User Browser
    ↓
DigitalOcean DNS (A records)
    ↓
Global Accelerator Static IPs (166.117.86.10, 166.117.206.102)
    ↓
AWS Private Network (optimized routing)
    ↓
Application Load Balancer (us-east-1)
    ↓
EC2 Targets (i-04ce1b112cd1f27d9, i-062f0c60bd182692c)
```

**Key Points:**
- SSL/TLS termination stays on the ALB (no certificate changes needed)
- Global Accelerator operates at Layer 4 (TCP) — just forwards encrypted traffic
- Static IPs advertised from AWS edge locations globally via anycast
- DigitalOcean DNS remains authoritative — only A record values changed

---

## Current Infrastructure

| Component | Value |
|-----------|-------|
| Domain | autheo.com |
| DNS Provider | DigitalOcean |
| Registrar | DigitalOcean |
| ALB Name | ll-prod-autheo-web-alb |
| ALB DNS | ll-prod-autheo-web-alb-393810859.us-east-1.elb.amazonaws.com |
| ALB Region | us-east-1 |
| ALB ARN | arn:aws:elasticloadbalancing:us-east-1:134857759015:loadbalancer/app/ll-prod-autheo-web-alb/ee6bd88a13ff8e26 |
| Target Group | ll-prod-autheo-web-tg |
| Target Group ARN | arn:aws:elasticloadbalancing:us-east-1:134857759015:targetgroup/ll-prod-autheo-web-tg/7ce6adf2fe6bc2f1 |
| EC2 Instance 1 | i-04ce1b112cd1f27d9 (10.16.3.52, us-east-1b) |
| EC2 Instance 2 | i-062f0c60bd182692c (10.16.2.253, us-east-1a) |

---

## Implementation Steps

### Step 1 — Create Global Accelerator

```powershell
aws globalaccelerator create-accelerator --name autheo-web-accelerator --ip-address-type IPV4 --enabled --region us-west-2
```

**Note:** Global Accelerator API is only available in us-west-2, but the service works globally.

**Output:**
```json
{
    "Accelerator": {
        "AcceleratorArn": "arn:aws:globalaccelerator::134857759015:accelerator/d9e6bde4-ad5f-4b4e-84fe-b5e67275fcbd",
        "Name": "autheo-web-accelerator",
        "IpAddressType": "IPV4",
        "Enabled": true,
        "IpSets": [
            {
                "IpFamily": "IPv4",
                "IpAddresses": [
                    "166.117.86.10",
                    "166.117.206.102"
                ],
                "IpAddressFamily": "IPv4"
            }
        ],
        "DnsName": "a2e99d3fb9b0d267b.awsglobalaccelerator.com",
        "Status": "IN_PROGRESS",
        "CreatedTime": "2026-02-04T21:08:00-05:00",
        "LastModifiedTime": "2026-02-04T21:08:01-05:00"
    }
}
```

**Save These Values:**
- Accelerator ARN: `arn:aws:globalaccelerator::134857759015:accelerator/d9e6bde4-ad5f-4b4e-84fe-b5e67275fcbd`
- Static IP 1: `166.117.86.10`
- Static IP 2: `166.117.206.102`
- DNS Name: `a2e99d3fb9b0d267b.awsglobalaccelerator.com`

---

### Step 2 — Create Listener

Listeners define which ports Global Accelerator accepts traffic on.

```powershell
aws globalaccelerator create-listener --accelerator-arn arn:aws:globalaccelerator::134857759015:accelerator/d9e6bde4-ad5f-4b4e-84fe-b5e67275fcbd --port-ranges FromPort=80,ToPort=80 FromPort=443,ToPort=443 --protocol TCP --region us-west-2
```

**Output:**
```json
{
    "Listener": {
        "ListenerArn": "arn:aws:globalaccelerator::134857759015:accelerator/d9e6bde4-ad5f-4b4e-84fe-b5e67275fcbd/listener/dac1c005",
        "PortRanges": [
            {
                "FromPort": 80,
                "ToPort": 80
            },
            {
                "FromPort": 443,
                "ToPort": 443
            }
        ],
        "Protocol": "TCP",
        "ClientAffinity": "NONE"
    }
}
```

**Save:**
- Listener ARN: `arn:aws:globalaccelerator::134857759015:accelerator/d9e6bde4-ad5f-4b4e-84fe-b5e67275fcbd/listener/dac1c005`

---

### Step 3 — Get ALB ARN

```powershell
aws elbv2 describe-load-balancers --names ll-prod-autheo-web-alb --region us-east-1 --query "LoadBalancers[0].LoadBalancerArn" --output text
```

**Output:**
```
arn:aws:elasticloadbalancing:us-east-1:134857759015:loadbalancer/app/ll-prod-autheo-web-alb/ee6bd88a13ff8e26
```

---

### Step 4 — Create Endpoint Group

Endpoint groups connect the listener to your actual backend resources (the ALB).

```powershell
aws globalaccelerator create-endpoint-group --listener-arn arn:aws:globalaccelerator::134857759015:accelerator/d9e6bde4-ad5f-4b4e-84fe-b5e67275fcbd/listener/dac1c005 --endpoint-group-region us-east-1 --endpoint-configurations EndpointId=arn:aws:elasticloadbalancing:us-east-1:134857759015:loadbalancer/app/ll-prod-autheo-web-alb/ee6bd88a13ff8e26,Weight=100 --region us-west-2
```

**Output:**
```json
{
    "EndpointGroup": {
        "EndpointGroupArn": "arn:aws:globalaccelerator::134857759015:accelerator/d9e6bde4-ad5f-4b4e-84fe-b5e67275fcbd/listener/dac1c005/endpoint-group/eb01b14b4002",
        "EndpointGroupRegion": "us-east-1",
        "EndpointDescriptions": [
            {
                "EndpointId": "arn:aws:elasticloadbalancing:us-east-1:134857759015:loadbalancer/app/ll-prod-autheo-web-alb/ee6bd88a13ff8e26",
                "Weight": 100,
                "HealthState": "HEALTHY",
                "ClientIPPreservationEnabled": true
            }
        ],
        "TrafficDialPercentage": 100.0,
        "HealthCheckPort": 80,
        "HealthCheckProtocol": "TCP",
        "HealthCheckIntervalSeconds": 30,
        "ThresholdCount": 3
    }
}
```

**Save:**
- Endpoint Group ARN: `arn:aws:globalaccelerator::134857759015:accelerator/d9e6bde4-ad5f-4b4e-84fe-b5e67275fcbd/listener/dac1c005/endpoint-group/eb01b14b4002`

**Note:** `HealthState: HEALTHY` confirms the connection to your ALB is working.

---

### Step 5 — Wait for Provisioning

Global Accelerator takes 3–5 minutes to provision and become active.

**Check Status:**
```powershell
aws globalaccelerator describe-accelerator --accelerator-arn arn:aws:globalaccelerator::134857759015:accelerator/d9e6bde4-ad5f-4b4e-84fe-b5e67275fcbd --region us-west-2 --query "Accelerator.Status" --output text
```

**Wait for:** `DEPLOYED`

**Monitor in Console:**
1. Go to AWS Console → **Global Accelerator**
2. Find **autheo-web-accelerator**
3. Wait for "Provisioning status" to show **"Deployed"**

---

### Step 6 — Test Before DNS Update

**CRITICAL:** Test these before updating DNS to avoid downtime.

```powershell
# Test HTTP
Invoke-WebRequest -Uri http://166.117.86.10 -Headers @{"Host"="autheo.com"} -Method Head
Invoke-WebRequest -Uri http://166.117.86.10 -Headers @{"Host"="www.autheo.com"} -Method Head

# Test HTTPS (most important — verifies SSL works)
Invoke-WebRequest -Uri https://166.117.86.10 -Headers @{"Host"="autheo.com"} -Method Head
Invoke-WebRequest -Uri https://166.117.86.10 -Headers @{"Host"="www.autheo.com"} -Method Head
```

**Expected Results:**
- All four should return **StatusCode: 200**
- HTTPS should show valid certificate

**If any fail:**
- Wait longer for provisioning to complete
- Check endpoint health (see Management Commands below)
- Verify ALB is healthy and responding

---

### Step 7 — Update DNS in DigitalOcean

Once tests pass, update DNS records to point to the Global Accelerator IPs.

#### Via DigitalOcean Control Panel

1. Go to **DigitalOcean Control Panel → Networking → Domains**
2. Click on **autheo.com**
3. Find the two A records for `autheo.com` (root domain)
4. Update/replace them:
   - Delete old A records (or edit if only 2 exist)
   - Ensure you have exactly 2 A records:
     - **Name:** `@` (or blank for root)
     - **Value:** `166.117.86.10`
     - **TTL:** `300`
     
     - **Name:** `@` (or blank for root)
     - **Value:** `166.117.206.102`
     - **TTL:** `300`
5. Verify `www` CNAME still points to ALB (or update to use Global Accelerator IPs too if preferred)
6. Click **Save**

#### Via doctl CLI

```bash
# List current records to get IDs
doctl compute domain-record list autheo.com

# Delete old A records (use actual record IDs from list output)
doctl compute domain-record delete autheo.com --record-id OLD_A1_ID --force
doctl compute domain-record delete autheo.com --record-id OLD_A2_ID --force

# Create new A records with Global Accelerator IPs
doctl compute domain-record create autheo.com --record-type A --record-name @ --record-data 166.117.86.10 --record-ttl 300

doctl compute domain-record create autheo.com --record-type A --record-name @ --record-data 166.117.206.102 --record-ttl 300
```

#### Via DigitalOcean API

```bash
# Set your API token
TOKEN="YOUR_DO_API_TOKEN"

# Delete old A records
curl -X DELETE "https://api.digitalocean.com/v2/domains/autheo.com/records/OLD_A1_ID" \
  -H "Authorization: Bearer $TOKEN"

curl -X DELETE "https://api.digitalocean.com/v2/domains/autheo.com/records/OLD_A2_ID" \
  -H "Authorization: Bearer $TOKEN"

# Create new A records
curl -X POST "https://api.digitalocean.com/v2/domains/autheo.com/records" \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "type": "A",
    "name": "@",
    "data": "166.117.86.10",
    "ttl": 300
  }'

curl -X POST "https://api.digitalocean.com/v2/domains/autheo.com/records" \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "type": "A",
    "name": "@",
    "data": "166.117.206.102",
    "ttl": 300
  }'
```

---

### Step 8 — Verify DNS Propagation

**Wait 3–5 minutes** for DNS caches to update (TTL was 300 seconds).

```powershell
# Check DNS resolution (bypass local cache with Google DNS)
nslookup autheo.com 8.8.8.8
nslookup www.autheo.com 8.8.8.8

# PowerShell alternative
Resolve-DnsName autheo.com -Type A -Server 8.8.8.8
Resolve-DnsName www.autheo.com -Server 8.8.8.8
```

**Expected:** Should return `166.117.86.10` and `166.117.206.102`

**Test Live Site:**
```powershell
Invoke-WebRequest -Uri https://autheo.com -Method Head
Invoke-WebRequest -Uri https://www.autheo.com -Method Head
```

**Browser Test (incognito window to avoid cache):**
- Navigate to `https://autheo.com`
- Navigate to `https://www.autheo.com`
- Verify SSL certificate is valid
- Click around to verify site functions normally

---

### Step 9 — Monitor Post-Cutover

Monitor for the first 30–60 minutes after cutover:

**CloudWatch Metrics (ALB):**
- TargetResponseTime should stay under 500ms
- HTTPCode_Target_5XX_Count should be 0 or low
- HealthyHostCount should remain 2
- RequestCount should show normal traffic

**Global Accelerator Metrics:**
- NewFlowCount — number of new connections
- ProcessedBytesIn / ProcessedBytesOut — traffic volume

**Application Logs:**
```powershell
# Connect to instance via SSM
aws ssm start-session --target i-04ce1b112cd1f27d9

# Inside session, check logs
tail -f /var/log/autheo/out.log
```

---

## Management Commands

### Check Accelerator Status

```powershell
aws globalaccelerator describe-accelerator --accelerator-arn arn:aws:globalaccelerator::134857759015:accelerator/d9e6bde4-ad5f-4b4e-84fe-b5e67275fcbd --region us-west-2
```

### Check Endpoint Health

```powershell
aws globalaccelerator describe-endpoint-group --endpoint-group-arn arn:aws:globalaccelerator::134857759015:accelerator/d9e6bde4-ad5f-4b4e-84fe-b5e67275fcbd/listener/dac1c005/endpoint-group/eb01b14b4002 --region us-west-2 --query "EndpointGroup.EndpointDescriptions[*].[EndpointId,HealthState]" --output table
```

**Expected Output:**
```
----------------------------------------------------------------------------------------------------
|                                        DescribeEndpointGroup                                      |
+-----------------------------------------------------------------------------------+---------------+
|  arn:aws:elasticloadbalancing:us-east-1:134857759015:loadbalancer/app/...       |  HEALTHY      |
+-----------------------------------------------------------------------------------+---------------+
```

### List All Accelerators

```powershell
aws globalaccelerator list-accelerators --region us-west-2
```

### Update Traffic Dial (Traffic Shifting)

If you need to gradually shift traffic or perform blue/green deployments:

```powershell
# Reduce traffic to 50%
aws globalaccelerator update-endpoint-group --endpoint-group-arn arn:aws:globalaccelerator::134857759015:accelerator/d9e6bde4-ad5f-4b4e-84fe-b5e67275fcbd/listener/dac1c005/endpoint-group/eb01b14b4002 --traffic-dial-percentage 50 --region us-west-2

# Restore to 100%
aws globalaccelerator update-endpoint-group --endpoint-group-arn arn:aws:globalaccelerator::134857759015:accelerator/d9e6bde4-ad5f-4b4e-84fe-b5e67275fcbd/listener/dac1c005/endpoint-group/eb01b14b4002 --traffic-dial-percentage 100 --region us-west-2
```

### Check ALB Target Health (Unchanged)

```powershell
aws elbv2 describe-target-health --target-group-arn arn:aws:elasticloadbalancing:us-east-1:134857759015:targetgroup/ll-prod-autheo-web-tg/7ce6adf2fe6bc2f1 --query "TargetHealthDescriptions[*].[Target.Id,TargetHealth.State]" --output table
```

### Disable/Enable Accelerator (Emergency)

```powershell
# Disable (stops accepting traffic)
aws globalaccelerator update-accelerator --accelerator-arn arn:aws:globalaccelerator::134857759015:accelerator/d9e6bde4-ad5f-4b4e-84fe-b5e67275fcbd --enabled=false --region us-west-2

# Re-enable
aws globalaccelerator update-accelerator --accelerator-arn arn:aws:globalaccelerator::134857759015:accelerator/d9e6bde4-ad5f-4b4e-84fe-b5e67275fcbd --enabled=true --region us-west-2
```

---

## Rollback Procedure

If you need to revert (unlikely, but documented for safety):

### Option 1 — Quick Rollback (Keep Global Accelerator)

Just update DNS back to direct ALB IPs:

```powershell
# Get current ALB IPs
nslookup ll-prod-autheo-web-alb-393810859.us-east-1.elb.amazonaws.com

# Update DigitalOcean A records back to those IPs
# (Via DO control panel or doctl)
```

**Time:** 2 minutes (DNS changes) + 5 minutes (propagation)

### Option 2 — Full Rollback (Remove Global Accelerator)

If you want to completely remove Global Accelerator:

1. **Update DNS first** (see Option 1)
2. **Wait 24 hours** for DNS caches to clear globally
3. **Delete resources in reverse order:**

```powershell
# Delete endpoint group
aws globalaccelerator delete-endpoint-group --endpoint-group-arn arn:aws:globalaccelerator::134857759015:accelerator/d9e6bde4-ad5f-4b4e-84fe-b5e67275fcbd/listener/dac1c005/endpoint-group/eb01b14b4002 --region us-west-2

# Delete listener
aws globalaccelerator delete-listener --listener-arn arn:aws:globalaccelerator::134857759015:accelerator/d9e6bde4-ad5f-4b4e-84fe-b5e67275fcbd/listener/dac1c005 --region us-west-2

# Disable accelerator first
aws globalaccelerator update-accelerator --accelerator-arn arn:aws:globalaccelerator::134857759015:accelerator/d9e6bde4-ad5f-4b4e-84fe-b5e67275fcbd --enabled=false --region us-west-2

# Wait a few minutes for it to fully disable

# Delete accelerator
aws globalaccelerator delete-accelerator --accelerator-arn arn:aws:globalaccelerator::134857759015:accelerator/d9e6bde4-ad5f-4b4e-84fe-b5e67275fcbd --region us-west-2
```

---

## Cost Analysis

### Global Accelerator Pricing (us-east-1)

| Item | Cost |
|------|------|
| Fixed Fee | $0.025/hour = **~$18.00/month** |
| Data Transfer (first 10 TB) | $0.015/GB |
| Data Transfer (next 40 TB) | $0.013/GB |
| Data Transfer (over 150 TB) | $0.011/GB |

**Example Monthly Costs:**

| Traffic Volume | Fixed Fee | Data Transfer | Total |
|---------------|-----------|---------------|-------|
| 100 GB | $18.00 | $1.50 | **$19.50** |
| 500 GB | $18.00 | $7.50 | **$25.50** |
| 1 TB | $18.00 | $15.00 | **$33.00** |
| 5 TB | $18.00 | $75.00 | **$93.00** |

**Comparison to Route 53:**
- Route 53: $0.50/month zone + $0.40 per million queries ≈ $4.50/month
- Global Accelerator: $18/month + data transfer ≈ $20–30/month for typical usage

**Trade-off:** Pay ~$15–25/month more for simplicity and avoiding DNS migration risk.

---

## Benefits

✅ **Static IPs that never change** (166.117.86.10, 166.117.206.102)  
✅ **No DNS migration required** — keeps existing DigitalOcean setup  
✅ **No subdomain risks** — other DNS records untouched  
✅ **Better performance** — AWS anycast network routes to nearest edge  
✅ **Automatic failover** — if ALB becomes unhealthy  
✅ **Layer 4 (TCP)** — SSL termination stays on ALB, no certificate changes  
✅ **Health checks included** — monitors ALB and can route around failures  
✅ **DDoS protection** — integrated with AWS Shield Standard (free)  
✅ **Simple rollback** — just change DNS back to ALB IPs

---

## Technical Details

### How Anycast Works

Global Accelerator uses **anycast IP addresses**. Both static IPs are advertised from multiple AWS edge locations worldwide:

1. User's DNS resolver gets both IPs: `166.117.86.10, 166.117.206.102`
2. User's network stack tries to connect to the first IP
3. BGP routing directs the connection to the nearest AWS edge location
4. AWS routes traffic over its private backbone to us-east-1
5. Traffic arrives at your ALB

**Benefits:**
- Latency reduction (10–25% faster than public internet)
- More reliable (avoids congested internet paths)
- DDoS mitigation (traffic inspected at edge)

### Client IP Preservation

Global Accelerator preserves the client's source IP address by default:
- `ClientIPPreservationEnabled: true` in endpoint configuration
- ALB sees the real client IP, not the Global Accelerator IP
- Application logs and security groups work normally

### SSL/TLS Flow

```
User → Global Accelerator (TCP passthrough) → ALB (SSL termination) → Targets
```

1. User initiates HTTPS connection to `166.117.86.10:443`
2. Global Accelerator forwards the encrypted TCP stream to ALB
3. ALB performs SSL handshake using its certificate
4. ALB decrypts, processes request, forwards to target
5. Response flows back encrypted end-to-end

**Key Point:** Global Accelerator never sees decrypted traffic. Your SSL certificate stays on the ALB.

---

## Monitoring & Alerts

### CloudWatch Metrics

**Global Accelerator Metrics:**
- `NewFlowCount` — New connections per minute
- `ProcessedBytesIn` — Inbound data processed
- `ProcessedBytesOut` — Outbound data processed

**ALB Metrics (unchanged):**
- `TargetResponseTime` — Should be <500ms
- `HTTPCode_Target_5XX_Count` — Should be 0 or very low
- `HealthyHostCount` — Should be 2
- `UnHealthyHostCount` — Should be 0

### Recommended Alarms

```powershell
# Alarm if endpoint becomes unhealthy
aws cloudwatch put-metric-alarm \
  --alarm-name autheo-ga-endpoint-unhealthy \
  --alarm-description "Global Accelerator endpoint unhealthy" \
  --metric-name HealthyEndpoints \
  --namespace AWS/GlobalAccelerator \
  --statistic Minimum \
  --period 60 \
  --evaluation-periods 2 \
  --threshold 1 \
  --comparison-operator LessThanThreshold \
  --dimensions Name=Accelerator,Value=d9e6bde4-ad5f-4b4e-84fe-b5e67275fcbd
```

---

## Troubleshooting

### Problem: Site unreachable after DNS update

**Check DNS resolution:**
```powershell
nslookup autheo.com 8.8.8.8
```

**Expected:** Should return `166.117.86.10` and `166.117.206.102`

**If still showing old IPs:**
- Wait 5–10 minutes for DNS propagation
- Clear local DNS cache (see below)
- Test from different network/device

**Clear DNS cache:**
- Mac: `sudo dscacheutil -flushcache; sudo killall -HUP mDNSResponder`
- Windows: `ipconfig /flushdns`
- Linux: `sudo systemd-resolve --flush-caches`

### Problem: SSL certificate error

**Verify certificate includes both domains:**
```powershell
aws acm describe-certificate --certificate-arn <YOUR_CERT_ARN> --query "Certificate.SubjectAlternativeNames"
```

**Must include:** `autheo.com` and `www.autheo.com`

**If missing www:** Request new certificate with both domains (see main support runbook)

### Problem: Endpoint showing unhealthy

**Check endpoint health:**
```powershell
aws globalaccelerator describe-endpoint-group --endpoint-group-arn arn:aws:globalaccelerator::134857759015:accelerator/d9e6bde4-ad5f-4b4e-84fe-b5e67275fcbd/listener/dac1c005/endpoint-group/eb01b14b4002 --region us-west-2
```

**If unhealthy, check ALB:**
```powershell
aws elbv2 describe-target-health --target-group-arn arn:aws:elasticloadbalancing:us-east-1:134857759015:targetgroup/ll-prod-autheo-web-tg/7ce6adf2fe6bc2f1
```

**Fix ALB issues first** — Global Accelerator health follows ALB health.

### Problem: High latency after migration

**Check routing:**
- Global Accelerator routes to nearest edge, then to us-east-1
- Some regions may see slightly higher latency if far from us-east-1
- Use CloudWatch metrics to compare before/after

**Mitigation:** Consider multi-region deployment with Global Accelerator endpoint groups in multiple regions.

---

## Resource ARNs Reference

| Resource | ARN/ID |
|----------|--------|
| Accelerator | arn:aws:globalaccelerator::134857759015:accelerator/d9e6bde4-ad5f-4b4e-84fe-b5e67275fcbd |
| Listener | arn:aws:globalaccelerator::134857759015:accelerator/d9e6bde4-ad5f-4b4e-84fe-b5e67275fcbd/listener/dac1c005 |
| Endpoint Group | arn:aws:globalaccelerator::134857759015:accelerator/d9e6bde4-ad5f-4b4e-84fe-b5e67275fcbd/listener/dac1c005/endpoint-group/eb01b14b4002 |
| ALB | arn:aws:elasticloadbalancing:us-east-1:134857759015:loadbalancer/app/ll-prod-autheo-web-alb/ee6bd88a13ff8e26 |
| Target Group | arn:aws:elasticloadbalancing:us-east-1:134857759015:targetgroup/ll-prod-autheo-web-tg/7ce6adf2fe6bc2f1 |
| Static IP 1 | 166.117.86.10 |
| Static IP 2 | 166.117.206.102 |
| DNS Name | a2e99d3fb9b0d267b.awsglobalaccelerator.com |

---

## Timeline

| Phase | Duration | Action |
|-------|----------|--------|
| Create Accelerator | 2 min | Run AWS CLI commands |
| Provisioning | 3–5 min | Wait for DEPLOYED status |
| Testing | 5 min | Verify HTTP/HTTPS work with IPs |
| DNS Update | 2 min | Update A records in DigitalOcean |
| DNS Propagation | 5 min | Wait for caches to update (TTL 300) |
| Verification | 10 min | Test site, check metrics |
| **Total** | **~25–30 min** | End-to-end cutover time |

---

## Support Resources

- **Global Accelerator Documentation:** https://docs.aws.amazon.com/global-accelerator/
- **AWS CLI GA Reference:** https://awscli.amazonaws.com/v2/documentation/api/latest/reference/globalaccelerator/index.html
- **AWS Support:** Via AWS Console
- **Pricing Calculator:** https://calculator.aws/

---

## Conclusion

AWS Global Accelerator provides the ideal balance for this scenario:
- Solves the ALB dynamic IP problem with static IPs
- Avoids DNS migration complexity and subdomain risks
- Improves performance via AWS's global network
- Minimal operational overhead (~$20–30/month)

**Status:** Successfully implemented on February 5, 2026. Static IPs active and DNS updated in DigitalOcean.
