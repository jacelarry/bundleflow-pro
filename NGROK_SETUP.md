# ngrok Setup Guide for M-Pesa Callbacks

## What is ngrok?
ngrok creates a secure tunnel from the internet to your localhost, giving you a public HTTPS URL.

## Installation

### Option 1: Download from website
1. Go to: https://ngrok.com/download
2. Download for Windows
3. Extract to a folder (e.g., C:\ngrok)
4. Add to PATH or run from that folder

### Option 2: Install via Chocolatey
```powershell
choco install ngrok
```

### Option 3: Install via Scoop
```powershell
scoop install ngrok
```

## Usage

### Step 1: Start your backend
```bash
cd e:/mpesa-complete/flutter/nestjs-mpesa-backend
npm run start:dev
```

Backend should be running on http://localhost:3000

### Step 2: Start ngrok (in a new terminal)
```bash
ngrok http 3000
```

### Step 3: Copy the HTTPS URL
You'll see output like:
```
ngrok

Session Status                online
Account                       Free (Sign up for more)
Version                       3.x.x
Region                        United States (us)
Latency                       -
Web Interface                 http://127.0.0.1:4040
Forwarding                    https://abc123-def456.ngrok-free.app -> http://localhost:3000

Connections                   ttl     opn     rt1     rt5     p50     p90
                              0       0       0.00    0.00    0.00    0.00
```

**Copy this URL:** `https://abc123-def456.ngrok-free.app`

### Step 4: Update your .env file
Open: `e:/mpesa-complete/flutter/nestjs-mpesa-backend/.env`

Update this line:
```env
DAR_AJA_CALLBACK_URL=https://abc123-def456.ngrok-free.app/mpesa/callback
```

### Step 5: Restart your backend
```bash
# Press Ctrl+C to stop
# Then start again:
npm run start:dev
```

### Step 6: Update Flutter app
In your Flutter app settings, set API URL to:
```
https://abc123-def456.ngrok-free.app
```

## Testing

### Test the callback endpoint:
```bash
curl https://abc123-def456.ngrok-free.app/mpesa/callback
```

### Test STK Push:
```bash
curl -X POST https://abc123-def456.ngrok-free.app/mpesa/trigger-stk \
  -H "Content-Type: application/json" \
  -d '{
    "phoneNumber": "254712345678",
    "amount": 20,
    "reference": "TEST"
  }'
```

## Important Notes

⚠️ **Free Tier Limitations:**
- URL changes every time you restart ngrok
- Limited to 40 connections/minute
- Session expires after 2 hours (need to restart)

✅ **Upgrade to ngrok Pro ($8/month) for:**
- Custom subdomain (e.g., `https://myapp.ngrok.io`)
- Permanent URL (doesn't change)
- No time limits
- More connections

## Alternative: ngrok with Custom Domain (Pro)

If you upgrade to ngrok Pro:
```bash
ngrok http 3000 --domain=myapp.ngrok.io
```

Then your URL is always: `https://myapp.ngrok.io`

## Monitoring

### View requests in browser:
Open: http://localhost:4040

This shows all HTTP requests going through ngrok in real-time!

## Troubleshooting

### "command not found: ngrok"
- Make sure ngrok is in your PATH
- Or run from the folder where you extracted it: `C:\ngrok\ngrok.exe http 3000`

### "ERR_NGROK_108"
- Your session expired (free tier)
- Just restart ngrok

### M-Pesa callback not working:
1. Check ngrok is running
2. Verify URL in .env matches ngrok URL exactly
3. Check ngrok dashboard (http://localhost:4040) for incoming requests
4. Ensure backend is running

## Production Alternative

For production, use a real hosting service instead of ngrok:
- Railway.app (Free tier)
- Render.com (Free tier)
- DigitalOcean ($6/month)
- Heroku ($7/month)

These give you permanent URLs that work 24/7!
