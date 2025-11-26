# ============================================
# STK PUSH CREDENTIALS CONFIGURATION
# ============================================

## Your Credentials from Safaricom:
- **Business Short Code**: 6811871
- **Passkey**: 3e7c4dad08a19f64a040dbe8bf90b8ad1b1979eaf91879bd53a8cfa09d090dd6
- **Consumer Key**: L9iAjAz2cP2UNLfFFGlICjpB97GoAf1rZhH2vQwk7MPFysiG
- **Consumer Secret**: AK7fjgOhLoCB5ri0RapUDJFoxMRbAUrkMuwsCvT6lg2pNaezn4PnMW07bYlnRURF

---

## How to Configure Backend:

### Step 1: Copy the .env.example file
```bash
cd e:/mpesa-complete/flutter/nestjs-mpesa-backend
cp .env.example .env
```

### Step 2: Edit the .env file
Open `.env` in your text editor and update these values:

```env
# ============================================
# YOUR STK PUSH CREDENTIALS
# ============================================
MPESA_CONSUMER_KEY=L9iAjAz2cP2UNLfFFGlICjpB97GoAf1rZhH2vQwk7MPFysiG
MPESA_CONSUMER_SECRET=AK7fjgOhLoCB5ri0RapUDJFoxMRbAUrkMuwsCvT6lg2pNaezn4PnMW07bYlnRURF
MPESA_SHORTCODE=6811871
MPESA_PASSKEY=3e7c4dad08a19f64a040dbe8bf90b8ad1b1979eaf91879bd53a8cfa09d090dd6
MPESA_ENV=production

# Daraja API Configuration (for triggerStkPush method)
DAR_AJA_CONSUMER_KEY=L9iAjAz2cP2UNLfFFGlICjpB97GoAf1rZhH2vQwk7MPFysiG
DAR_AJA_CONSUMER_SECRET=AK7fjgOhLoCB5ri0RapUDJFoxMRbAUrkMuwsCvT6lg2pNaezn4PnMW07bYlnRURF
DAR_AJA_BUSINESS_SHORTCODE=6811871
DAR_AJA_PASSKEY=3e7c4dad08a19f64a040dbe8bf90b8ad1b1979eaf91879bd53a8cfa09d090dd6
DAR_AJA_CALLBACK_URL=http://your-server-ip:3000/mpesa/callback
DAR_AJA_ENVIRONMENT=production

# Enable instant bundle delivery
AUTO_GRANT_BUNDLE=true

# Database - Update with your PostgreSQL credentials
DATABASE_URL=postgresql://postgres:password@localhost:5432/mpesa_db?schema=public

# JWT Secret
JWT_SECRET=change_this_to_a_random_secret_key

# API Key
API_KEY=your_api_key_here
```

### Step 3: Update Callback URL

**IMPORTANT**: You need to set up a public URL for M-Pesa callbacks.

**Options:**

1. **Use ngrok for testing** (Recommended for development):
   ```bash
   # Install ngrok: https://ngrok.com/download
   ngrok http 3000
   
   # Copy the HTTPS URL (e.g., https://abc123.ngrok.io)
   # Update DAR_AJA_CALLBACK_URL to: https://abc123.ngrok.io/mpesa/callback
   ```

2. **Deploy to production server**:
   - Deploy backend to VPS/Cloud
   - Get domain with SSL (e.g., https://api.yourdomain.com)
   - Update `DAR_AJA_CALLBACK_URL=https://api.yourdomain.com/mpesa/callback`

3. **Register callback URL with Safaricom**:
   - Go to Safaricom Developer Portal
   - Navigate to your app settings
   - Add the callback URL

---

## Quick Start Commands:

```bash
# Navigate to backend
cd e:/mpesa-complete/flutter/nestjs-mpesa-backend

# Copy environment file
cp .env.example .env

# Edit .env file (use notepad, VS Code, or any editor)
notepad .env

# Install dependencies
npm install

# Setup database
npx prisma generate
npx prisma migrate dev

# Start server
npm run start:dev
```

Server will run on: http://localhost:3000

---

## Test the Configuration:

### 1. Check if server starts:
```bash
npm run start:dev
```

You should see:
```
[Nest] INFO [NestApplication] Nest application successfully started
```

### 2. Test STK Push endpoint:
```bash
curl -X POST http://localhost:3000/mpesa/trigger-stk \
  -H "Content-Type: application/json" \
  -d '{
    "phoneNumber": "254712345678",
    "amount": 20,
    "reference": "TEST_BUNDLE"
  }'
```

### 3. Check M-Pesa callback endpoint:
```bash
curl http://localhost:3000/mpesa/callback
```

---

## Troubleshooting:

### Error: "Failed to get access token"
- Check MPESA_CONSUMER_KEY and MPESA_CONSUMER_SECRET
- Verify you're using production credentials (not sandbox)
- Check internet connection

### Error: "Invalid passkey"
- Verify MPESA_PASSKEY matches exactly from email
- No extra spaces or characters

### STK Push not received on phone:
- Verify phone number format: 254XXXXXXXXX
- Check MPESA_SHORTCODE is correct (6811871)
- Ensure callback URL is publicly accessible
- Check M-Pesa service is active on the phone

### Database connection error:
- Update DATABASE_URL with your PostgreSQL credentials
- Ensure PostgreSQL is running
- Run `npx prisma migrate dev`

---

## Security Notes:

⚠️ **IMPORTANT**: 
- Never commit `.env` file to git (it's already in .gitignore)
- Keep your credentials secure
- Use strong JWT_SECRET in production
- Enable HTTPS in production
- Whitelist Safaricom IPs for callback endpoint

---

## Next Steps:

1. ✅ Configure `.env` with your credentials
2. ✅ Set up ngrok or public server for callbacks
3. ✅ Start the backend server
4. ✅ Test STK push with your phone number
5. ✅ Configure Flutter app with backend URL
6. ✅ Create interactive SMS menus
7. ✅ Send to clients and test the flow!

---

**Your credentials are ready to use!** 🎉
