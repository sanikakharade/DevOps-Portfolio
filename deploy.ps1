$STORAGE_ACCOUNT = "sanikaportfolio"
$RESOURCE_GROUP  = "rg-portfolio"
$COMMIT_MESSAGE  = "update portfolio"

Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "   Portfolio Deployment Script" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

Write-Host "Step 1: Pushing changes to GitHub..." -ForegroundColor Yellow
git add .
$changes = git status --porcelain
if ($changes) {
    git commit -m $COMMIT_MESSAGE
    git push
    Write-Host "Code pushed to GitHub" -ForegroundColor Green
} else {
    Write-Host "No git changes to commit" -ForegroundColor Gray
}

Write-Host ""
Write-Host "Step 2: Uploading files to Azure Storage..." -ForegroundColor Yellow
az storage blob upload-batch --account-name $STORAGE_ACCOUNT --source "." --destination '$web' --overwrite --output none
Write-Host "Files uploaded to Azure" -ForegroundColor Green
Write-Host ""

Write-Host "Step 3: Getting your live site URL..." -ForegroundColor Yellow
$url = az storage account show --name $STORAGE_ACCOUNT --resource-group $RESOURCE_GROUP --query "primaryEndpoints.web" --output tsv

Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  Deployment Complete!" -ForegroundColor Green
Write-Host "  Live URL: $url" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
