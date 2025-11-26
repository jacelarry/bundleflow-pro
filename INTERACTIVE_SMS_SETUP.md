# Interactive SMS & Bundle Automation - Setup Guide

## 🎯 Overview
This system allows clients to receive STK push payments when they reply to SMS menus, with instant automated bundle delivery.

---

## 📱 Flutter App Setup

### 1. Install Dependencies
```bash
cd e:/mpesa-complete/flutter/mass_sms_app
flutter pub get
```

### 2. Configure Backend URL
In the app, go to **Settings** → **Buy Tokens** and set your backend API URL:
- Development: `http://192.168.100.16:3000`
- Production: `https://your-domain.com`

### 3. Grant Permissions
The app needs these permissions (will request on first run):
- ✅ SMS Read/Receive (for listening to incoming SMS)
- ✅ Phone Call (for USSD dialing in Agent mode)

---

## 🖥️ Backend Setup

### 1. Environment Variables
Edit `nestjs-mpesa-backend/.env` and configure:

```env
# M-Pesa Daraja API
DAR_AJA_CONSUMER_KEY=your_consumer_key
DAR_AJA_CONSUMER_SECRET=your_consumer_secret
DAR_AJA_BUSINESS_SHORTCODE=174379
DAR_AJA_PASSKEY=your_passkey
DAR_AJA_CALLBACK_URL=https://yourdomain.com/mpesa/callback
DAR_AJA_ENVIRONMENT=sandbox  # or 'production'

# Enable instant bundle delivery
AUTO_GRANT_BUNDLE=true

# Database
DATABASE_URL=postgresql://user:password@localhost:5432/mpesa_db
```

### 2. Database Setup
```bash
cd e:/mpesa-complete/flutter/nestjs-mpesa-backend
npm install
npx prisma generate
npx prisma migrate dev
npx prisma db seed  # Optional: seed bundles
```

### 3. Start Backend
```bash
npm run start:dev
```

Backend will run on `http://localhost:3000`

---

## 🎬 How to Use

### Creating Interactive SMS Menus

1. **Open Flutter App** → **Interactive SMS**
2. **Create New Menu**:
   - Menu Name: "Data Bundles"
   - Header: "Welcome! Choose your bundle:"
   - Till Number: "174379" (your M-Pesa till)
   
3. **Add Options**:
   - Option 1: "20MB Daily" - Price: 20 - Details: "BUNDLE_20MB"
   - Option 2: "100MB Weekly" - Price: 50 - Details: "BUNDLE_100MB"
   - Option 3: "1GB Monthly" - Price: 100 - Details: "BUNDLE_1GB"
   
4. **Save Menu**

### Sending to Clients

1. **Select Menu** → **Send to Contacts**
2. Choose recipients from contacts or Excel
3. Send via Phone SMS or API

**Client receives:**
```
Welcome! Choose your bundle:
1. 20MB Daily - KES 20
2. 100MB Weekly - KES 50
3. 1GB Monthly - KES 100

Reply with option number to purchase.
```

### Client Interaction

1. **Client replies:** "1"
2. **Client receives:** STK Push for KES 20
3. **Client enters:** M-Pesa PIN
4. **Payment goes to:** Your Till Number
5. **Bundle delivered:** Instantly! ✅

**No expiry!** Client can reply "1" again tomorrow and get another STK push.

---

## 🤖 Bundle Automation (Agent Mode)

### Option 1: Auto-Grant (Recommended)
Set `AUTO_GRANT_BUNDLE=true` in backend `.env`
- ✅ Instant delivery
- ✅ No manual intervention
- ✅ Works for all payments

### Option 2: Agent Phone (Manual USSD)
Use a dedicated Android phone as "Agent":

1. **Open App** → **Settings** → **Bundle Agent Dashboard**
2. **Configure** Till Number (optional filter)
3. **Press** "START AGENT"
4. Agent polls backend every 15 seconds
5. Executes USSD codes automatically
6. Confirms delivery back to backend

**Agent Phone Requirements:**
- Android device with SIM card
- Active data bundle
- App running in background
- USSD access enabled

---

## 📊 Backend Endpoints

### STK Push Trigger
```http
POST /mpesa/trigger-stk
Content-Type: application/json

{
  "phoneNumber": "254712345678",
  "amount": 20,
  "reference": "BUNDLE_20MB"
}
```

### M-Pesa Callback
```http
POST /mpesa/callback
Content-Type: application/json

{
  "Body": {
    "stkCallback": {
      "CallbackMetadata": {
        "Item": [
          { "Name": "Amount", "Value": 20 },
          { "Name": "PhoneNumber", "Value": "254712345678" },
          { "Name": "MpesaReceiptNumber", "Value": "ABC123" }
        ]
      }
    }
  }
}
```

### Get Queued Payments (for Agent)
```http
GET /mpesa/payments/queued?till=174379
```

### Confirm Delivery
```http
POST /mpesa/payments/confirm-delivery
Content-Type: application/json

{
  "id": 123,
  "success": true,
  "details": { "ussd": "*180*1*1#" }
}
```

---

## 🗄️ Database Schema

### Bundles Table
```sql
CREATE TABLE "Bundle" (
  id SERIAL PRIMARY KEY,
  name TEXT NOT NULL,
  price FLOAT NOT NULL,
  code TEXT UNIQUE  -- Matches to payment reference
);
```

**Example Bundles:**
```sql
INSERT INTO "Bundle" (name, price, code) VALUES
  ('20MB Daily', 20, 'BUNDLE_20MB'),
  ('100MB Weekly', 50, 'BUNDLE_100MB'),
  ('1GB Monthly', 100, 'BUNDLE_1GB');
```

### Payments Table
Payment statuses:
- `PENDING_STK` - STK push sent, awaiting payment
- `QUEUED` - Payment received, awaiting bundle delivery
- `COMPLETED` - Bundle delivered successfully
- `FAILED` - Delivery failed

---

## 🔍 Troubleshooting

### SMS Not Being Received
1. Check SMS permissions granted
2. Verify `SmsListenerService` initialized in `main.dart`
3. Check logs: `flutter logs`

### STK Push Not Triggering
1. Verify backend URL in app settings
2. Check backend is running: `curl http://localhost:3000/mpesa/trigger-stk`
3. Verify M-Pesa credentials in `.env`

### Bundles Not Delivered
1. Check `AUTO_GRANT_BUNDLE=true` in `.env`
2. Verify bundle exists in database with matching code
3. Check backend logs for errors
4. Verify payment status: `SELECT * FROM "Payment" WHERE status = 'QUEUED';`

### Agent Not Working
1. Ensure phone has active SIM
2. Check USSD codes are correct for your network
3. Verify backend URL configured in app
4. Check agent logs in dashboard

---

## 🚀 Production Deployment

### Backend
1. Deploy to VPS/Cloud (DigitalOcean, AWS, etc.)
2. Set up HTTPS with SSL certificate
3. Configure M-Pesa callback URL to your domain
4. Set `DAR_AJA_ENVIRONMENT=production`
5. Use production M-Pesa credentials

### Database
1. Use managed PostgreSQL (AWS RDS, DigitalOcean, etc.)
2. Enable backups
3. Set strong passwords

### Security
1. Change `JWT_SECRET` to strong random string
2. Set `API_KEY` for webhook protection
3. Enable CORS only for your domain
4. Use environment variables (never commit `.env`)

---

## 📈 Monitoring

### Backend Logs
```bash
# View logs
npm run start:dev

# Check queued payments
curl http://localhost:3000/mpesa/payments/queued
```

### Flutter Logs
```bash
flutter logs
```

### Database Queries
```sql
-- Check recent payments
SELECT * FROM "Payment" ORDER BY "createdAt" DESC LIMIT 10;

-- Check bundle grants
SELECT * FROM "Payment" WHERE meta->>'grantedBundleId' IS NOT NULL;

-- Check failed deliveries
SELECT * FROM "Payment" WHERE status = 'FAILED';
```

---

## 💡 Tips

1. **Test in Sandbox First**: Use M-Pesa sandbox before going live
2. **Monitor Queued Payments**: Set up alerts for stuck payments
3. **Bundle Codes**: Use clear, unique codes (e.g., `BUNDLE_20MB`)
4. **Till Number**: Use same till number in menus and backend config
5. **Client Experience**: Keep menu messages short and clear

---

## 📞 Support

For issues:
1. Check backend logs
2. Check Flutter logs
3. Verify database records
4. Test endpoints with Postman/curl

---

**Status: ✅ READY TO USE**

The system is fully implemented and ready for testing!
