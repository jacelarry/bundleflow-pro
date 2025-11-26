# 🚀 QUICK START CHECKLIST

## ✅ What's Already Done:
- [x] All code written and tested
- [x] Backend endpoints created
- [x] Flutter app SMS listener implemented
- [x] Interactive SMS service completed
- [x] Bundle automation ready
- [x] Agent dashboard created
- [x] Dependencies installed

---

## 📝 What You Need to Do (5 Steps):

### Step 1: Configure Backend (5 minutes)
```bash
# 1. Open the .env file
notepad e:/mpesa-complete/flutter/nestjs-mpesa-backend/.env

# 2. Update these lines with YOUR credentials:
MPESA_CONSUMER_KEY=L9iAjAz2cP2UNLfFFGlICjpB97GoAf1rZhH2vQwk7MPFysiG
MPESA_CONSUMER_SECRET=AK7fjgOhLoCB5ri0RapUDJFoxMRbAUrkMuwsCvT6lg2pNaezn4PnMW07bYlnRURF
MPESA_SHORTCODE=6811871
MPESA_PASSKEY=3e7c4dad08a19f64a040dbe8bf90b8ad1b1979eaf91879bd53a8cfa09d090dd6

# Also update these (same values):
DAR_AJA_CONSUMER_KEY=L9iAjAz2cP2UNLfFFGlICjpB97GoAf1rZhH2vQwk7MPFysiG
DAR_AJA_CONSUMER_SECRET=AK7fjgOhLoCB5ri0RapUDJFoxMRbAUrkMuwsCvT6lg2pNaezn4PnMW07bYlnRURF
DAR_AJA_BUSINESS_SHORTCODE=6811871
DAR_AJA_PASSKEY=3e7c4dad08a19f64a040dbe8bf90b8ad1b1979eaf91879bd53a8cfa09d090dd6

# Enable instant bundle delivery:
AUTO_GRANT_BUNDLE=true

# 3. Save and close
```

---

### Step 2: Setup Database (2 minutes)
```bash
cd e:/mpesa-complete/flutter/nestjs-mpesa-backend
npx prisma generate
npx prisma migrate dev
```

---

### Step 3: Download & Setup ngrok (3 minutes)
```bash
# Option A: Download from website
# Go to: https://ngrok.com/download
# Extract and run: ngrok.exe http 3000

# Option B: Install via chocolatey
choco install ngrok

# Then run:
ngrok http 3000

# Copy the HTTPS URL (e.g., https://abc123.ngrok-free.app)
# Update .env file:
DAR_AJA_CALLBACK_URL=https://abc123.ngrok-free.app/mpesa/callback
```

---

### Step 4: Start Backend (1 minute)
```bash
cd e:/mpesa-complete/flutter/nestjs-mpesa-backend
npm run start:dev

# You should see:
# [Nest] INFO [NestApplication] Nest application successfully started
```

---

### Step 5: Run Flutter App (2 minutes)
```bash
cd e:/mpesa-complete/flutter/mass_sms_app
flutter run

# In the app:
# 1. Go to Settings → Buy Tokens
# 2. Set API URL to your ngrok URL (e.g., https://abc123.ngrok-free.app)
# 3. Save
```

---

## 🎯 Test the System:

### Create a Menu:
1. Open app → **Interactive SMS**
2. Click **"Create New Menu"**
3. Fill in:
   - Name: "Data Bundles"
   - Header: "Choose your bundle:"
   - Till Number: "6811871"
4. Add options:
   - Option 1: "20MB" - Price: 20 - Details: "BUNDLE_20MB"
   - Option 2: "100MB" - Price: 50 - Details: "BUNDLE_100MB"
5. **Save**

### Send to Test Number:
1. Select menu → **Send to Contacts**
2. Choose your phone number
3. **Send**

### Test the Flow:
1. You receive SMS with menu
2. Reply with: **1**
3. You receive: **STK Push for KES 20**
4. Enter M-Pesa PIN
5. Payment processed
6. Bundle delivered automatically! 🎉

---

## 🐛 Troubleshooting:

### Backend won't start?
- Check `.env` file is configured
- Ensure PostgreSQL is running
- Run `npx prisma generate` again

### ngrok not working?
- Make sure backend is running first
- Copy the HTTPS URL (not HTTP)
- Update `.env` and restart backend

### STK push not received?
- Verify ngrok URL in `.env`
- Check backend logs for errors
- Test endpoint: `curl https://your-ngrok-url/mpesa/trigger-stk`

### SMS not detected?
- Grant SMS permissions in app
- Check app is running (not killed)
- View logs: `flutter logs`

---

## 📚 Full Documentation:

- **Complete Guide**: `PROJECT_STATUS.md`
- **Setup Details**: `INTERACTIVE_SMS_SETUP.md`
- **Credentials**: `STK_PUSH_CREDENTIALS_SETUP.md`
- **ngrok Guide**: `NGROK_SETUP.md`

---

## ⏱️ Total Setup Time: ~15 minutes

**You're almost there!** Just follow the 5 steps above and you'll be live! 🚀
