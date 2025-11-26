# Interactive SMS System - Quick Setup Script
# Run this step by step to get your system running

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  Interactive SMS & Bundle Automation  " -ForegroundColor Cyan
Write-Host "         Quick Setup Guide             " -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# Step 1: Check if .env exists
Write-Host "[Step 1] Checking backend configuration..." -ForegroundColor Yellow
$envPath = "e:/mpesa-complete/flutter/nestjs-mpesa-backend/.env"
if (Test-Path $envPath) {
    Write-Host "✓ .env file exists" -ForegroundColor Green
} else {
    Write-Host "✗ .env file not found. Creating from template..." -ForegroundColor Red
    Copy-Item "e:/mpesa-complete/flutter/nestjs-mpesa-backend/.env.example" $envPath
    Write-Host "✓ Created .env file" -ForegroundColor Green
    Write-Host ""
    Write-Host "⚠️  IMPORTANT: You need to edit the .env file!" -ForegroundColor Yellow
    Write-Host "   Update these values:" -ForegroundColor Yellow
    Write-Host "   - MPESA_CONSUMER_KEY=L9iAjAz2cP2UNLfFFGlICjpB97GoAf1rZhH2vQwk7MPFysiG" -ForegroundColor White
    Write-Host "   - MPESA_CONSUMER_SECRET=AK7fjgOhLoCB5ri0RapUDJFoxMRbAUrkMuwsCvT6lg2pNaezn4PnMW07bYlnRURF" -ForegroundColor White
    Write-Host "   - MPESA_SHORTCODE=6811871" -ForegroundColor White
    Write-Host "   - MPESA_PASSKEY=3e7c4dad08a19f64a040dbe8bf90b8ad1b1979eaf91879bd53a8cfa09d090dd6" -ForegroundColor White
    Write-Host "   - AUTO_GRANT_BUNDLE=true" -ForegroundColor White
    Write-Host ""
    Write-Host "   Also update DAR_AJA_* variables with the same values" -ForegroundColor White
    Write-Host ""
    $continue = Read-Host "Press Enter after you've edited the .env file"
}

Write-Host ""

# Step 2: Check database
Write-Host "[Step 2] Checking database setup..." -ForegroundColor Yellow
$dbUrl = (Get-Content $envPath | Select-String "DATABASE_URL").ToString()
if ($dbUrl -match "localhost") {
    Write-Host "✓ Database URL configured" -ForegroundColor Green
    Write-Host "   Running Prisma migrations..." -ForegroundColor Cyan
    Set-Location "e:/mpesa-complete/flutter/nestjs-mpesa-backend"
    npx prisma generate
    npx prisma migrate dev --name init
    Write-Host "✓ Database setup complete" -ForegroundColor Green
} else {
    Write-Host "⚠️  Please configure DATABASE_URL in .env" -ForegroundColor Yellow
}

Write-Host ""

# Step 3: Check ngrok
Write-Host "[Step 3] Checking ngrok setup..." -ForegroundColor Yellow
$ngrokInstalled = Get-Command ngrok -ErrorAction SilentlyContinue
if ($ngrokInstalled) {
    Write-Host "✓ ngrok is installed" -ForegroundColor Green
    Write-Host ""
    Write-Host "To start ngrok:" -ForegroundColor Cyan
    Write-Host "   1. Open a new terminal" -ForegroundColor White
    Write-Host "   2. Run: ngrok http 3000" -ForegroundColor White
    Write-Host "   3. Copy the HTTPS URL (e.g., https://abc123.ngrok-free.app)" -ForegroundColor White
    Write-Host "   4. Update DAR_AJA_CALLBACK_URL in .env" -ForegroundColor White
    Write-Host ""
} else {
    Write-Host "✗ ngrok not found" -ForegroundColor Red
    Write-Host "   Download from: https://ngrok.com/download" -ForegroundColor Yellow
    Write-Host "   Or install via chocolatey: choco install ngrok" -ForegroundColor Yellow
}

Write-Host ""

# Step 4: Summary
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "           NEXT STEPS                   " -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "1. Start Backend:" -ForegroundColor Yellow
Write-Host "   cd e:/mpesa-complete/flutter/nestjs-mpesa-backend" -ForegroundColor White
Write-Host "   npm run start:dev" -ForegroundColor White
Write-Host ""
Write-Host "2. Start ngrok (in new terminal):" -ForegroundColor Yellow
Write-Host "   ngrok http 3000" -ForegroundColor White
Write-Host "   Copy the HTTPS URL and update .env" -ForegroundColor White
Write-Host ""
Write-Host "3. Start Flutter App:" -ForegroundColor Yellow
Write-Host "   cd e:/mpesa-complete/flutter/mass_sms_app" -ForegroundColor White
Write-Host "   flutter run" -ForegroundColor White
Write-Host ""
Write-Host "4. Configure App:" -ForegroundColor Yellow
Write-Host "   - Open app → Settings → Buy Tokens" -ForegroundColor White
Write-Host "   - Set API URL to your ngrok URL" -ForegroundColor White
Write-Host ""
Write-Host "5. Create Interactive SMS Menu:" -ForegroundColor Yellow
Write-Host "   - Open app → Interactive SMS" -ForegroundColor White
Write-Host "   - Create new menu with options" -ForegroundColor White
Write-Host "   - Send to test number" -ForegroundColor White
Write-Host ""
Write-Host "6. Test:" -ForegroundColor Yellow
Write-Host "   - Reply with option number (e.g., '1')" -ForegroundColor White
Write-Host "   - Receive STK push" -ForegroundColor White
Write-Host "   - Complete payment" -ForegroundColor White
Write-Host "   - Bundle delivered automatically!" -ForegroundColor White
Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "For detailed help, see:" -ForegroundColor Cyan
Write-Host "  - PROJECT_STATUS.md" -ForegroundColor White
Write-Host "  - INTERACTIVE_SMS_SETUP.md" -ForegroundColor White
Write-Host "  - NGROK_SETUP.md" -ForegroundColor White
Write-Host "========================================" -ForegroundColor Cyan
