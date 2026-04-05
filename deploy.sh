#!/bin/bash
# ============================================================
#  Azure Static Website Hosting — Full Deployment Script
#  Replace the variables in the CONFIG section before running
# ============================================================

set -e  # Exit on any error

# ─── CONFIG ──────────────────────────────────────────────────
RESOURCE_GROUP="rg-portfolio"
LOCATION="centralindia"
STORAGE_ACCOUNT="stportfolio$(shuf -i 1000-9999 -n 1)"   # must be globally unique
CDN_PROFILE="cdn-portfolio"
CDN_ENDPOINT="endpoint-portfolio"
# CUSTOM_DOMAIN="www.yourdomain.com"   # uncomment if you have a domain
# ─────────────────────────────────────────────────────────────

echo ""
echo "╔══════════════════════════════════════════════════╗"
echo "║    Azure Static Website Deployment Script        ║"
echo "╚══════════════════════════════════════════════════╝"
echo ""

# ─── STEP 1: Login (skip if already logged in) ───────────────
echo "▶ Step 1: Checking Azure login..."
az account show &> /dev/null || az login
echo "✔  Logged in."
echo ""

# ─── STEP 2: Create Resource Group ───────────────────────────
echo "▶ Step 2: Creating Resource Group..."
az group create \
  --name "$RESOURCE_GROUP" \
  --location "$LOCATION" \
  --output table
echo "✔  Resource group '$RESOURCE_GROUP' ready."
echo ""

# ─── STEP 3: Create Storage Account ──────────────────────────
echo "▶ Step 3: Creating Storage Account..."
az storage account create \
  --name "$STORAGE_ACCOUNT" \
  --resource-group "$RESOURCE_GROUP" \
  --location "$LOCATION" \
  --sku Standard_LRS \
  --kind StorageV2 \
  --output table
echo "✔  Storage account '$STORAGE_ACCOUNT' created."
echo ""

# ─── STEP 4: Enable Static Website ───────────────────────────
echo "▶ Step 4: Enabling Static Website hosting..."
az storage blob service-properties update \
  --account-name "$STORAGE_ACCOUNT" \
  --static-website \
  --index-document "index.html" \
  --404-document "404.html" \
  --output table
echo "✔  Static website hosting enabled."
echo ""

# ─── STEP 5: Upload files ────────────────────────────────────
echo "▶ Step 5: Uploading website files..."
az storage blob upload-batch \
  --account-name "$STORAGE_ACCOUNT" \
  --source "." \
  --destination '$web' \
  --overwrite \
  --output table
echo "✔  Files uploaded to \$web container."
echo ""

# ─── STEP 6: Get Static Website URL ──────────────────────────
echo "▶ Step 6: Retrieving website URL..."
STATIC_URL=$(az storage account show \
  --name "$STORAGE_ACCOUNT" \
  --resource-group "$RESOURCE_GROUP" \
  --query "primaryEndpoints.web" \
  --output tsv)
echo "✔  Your site is live at: $STATIC_URL"
echo ""

# ─── STEP 7: Create Azure CDN Profile ────────────────────────
echo "▶ Step 7: Creating Azure CDN Profile..."
az cdn profile create \
  --name "$CDN_PROFILE" \
  --resource-group "$RESOURCE_GROUP" \
  --sku Standard_Microsoft \
  --output table
echo "✔  CDN profile '$CDN_PROFILE' created."
echo ""

# ─── STEP 8: Create CDN Endpoint pointing to Storage ─────────
echo "▶ Step 8: Creating CDN Endpoint..."
STORAGE_HOST=$(echo "$STATIC_URL" | sed 's|https://||' | sed 's|/||')
az cdn endpoint create \
  --name "$CDN_ENDPOINT" \
  --profile-name "$CDN_PROFILE" \
  --resource-group "$RESOURCE_GROUP" \
  --origin "$STORAGE_HOST" \
  --origin-host-header "$STORAGE_HOST" \
  --enable-compression true \
  --output table
CDN_URL="https://$CDN_ENDPOINT.azureedge.net"
echo "✔  CDN endpoint created: $CDN_URL"
echo ""

# ─── STEP 9 (Optional): Custom Domain & HTTPS ────────────────
# Uncomment below if you have a custom domain
# echo "▶ Step 9: Adding custom domain..."
# az cdn custom-domain create \
#   --endpoint-name "$CDN_ENDPOINT" \
#   --profile-name "$CDN_PROFILE" \
#   --resource-group "$RESOURCE_GROUP" \
#   --name "my-custom-domain" \
#   --hostname "$CUSTOM_DOMAIN"
#
# az cdn custom-domain enable-https \
#   --endpoint-name "$CDN_ENDPOINT" \
#   --profile-name "$CDN_PROFILE" \
#   --resource-group "$RESOURCE_GROUP" \
#   --name "my-custom-domain"
# echo "✔  Custom domain and HTTPS configured."

# ─── DONE ─────────────────────────────────────────────────────
echo "╔══════════════════════════════════════════════════╗"
echo "║                 DEPLOYMENT COMPLETE              ║"
echo "╠══════════════════════════════════════════════════╣"
echo "║  Static Site URL : $STATIC_URL"
echo "║  CDN URL         : $CDN_URL"
echo "║  Resource Group  : $RESOURCE_GROUP"
echo "║  Storage Account : $STORAGE_ACCOUNT"
echo "╚══════════════════════════════════════════════════╝"
echo ""
echo "NOTE: CDN propagation takes 10-15 minutes."
