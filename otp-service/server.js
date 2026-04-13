const express = require('express');
const bodyParser = require('body-parser');
const cors = require('cors');
const twilio = require('twilio');

const app = express();
const port = 3000;

app.use(cors());
app.use(bodyParser.json());

const accountSid = process.env.TWILIO_ACCOUNT_SID;
const authToken = process.env.TWILIO_AUTH_TOKEN;

const twilioClient = twilio(accountSid, authToken);

app.post('/send-otp', async (req, res) => {
  const { phone, otp } = req.body;

  try {
    await twilioClient.messages.create({
      body: `Your OTP is: ${otp}`,
      from: '+15392088550',
      to: phone,
    });
    res.status(200).send({ message: 'OTP sent successfully' });
  } catch (error) {
    res.status(500).send({ message: 'Failed to send OTP', error });
  }
});

app.listen(port, () => {
  console.log(`Server running at http://localhost:${port}`);
});