const Stripe = require("stripe");

const stripeApiVersion = "2024-06-20";
const minimumAmount = 50;
const allowedCurrencies = new Set(["pkr"]);

module.exports = async function handler(req, res) {
  setCorsHeaders(res);

  if (req.method === "OPTIONS") {
    res.status(204).end();
    return;
  }

  if (req.method === "GET") {
    sendJson(res, 200, {
      ok: true,
      endpoint: "/api/create-payment-intent",
      method: "POST",
    });
    return;
  }

  if (req.method !== "POST") {
    sendJson(res, 405, {error: "Method not allowed."});
    return;
  }

  const stripeSecretKey = process.env.STRIPE_SECRET_KEY;
  if (!stripeSecretKey) {
    sendJson(res, 500, {
      error: "STRIPE_SECRET_KEY is missing on the payment server.",
    });
    return;
  }

  try {
    const body = typeof req.body === "string" ? JSON.parse(req.body) : req.body || {};
    const amount = body.amount;
    const currency = String(body.currency || "pkr").toLowerCase();
    const listingId = String(body.listingId || "");

    if (!Number.isInteger(amount) || amount < minimumAmount) {
      sendJson(res, 400, {error: "A valid amount is required."});
      return;
    }

    if (!allowedCurrencies.has(currency)) {
      sendJson(res, 400, {error: "Unsupported currency."});
      return;
    }

    const stripe = new Stripe(stripeSecretKey, {
      apiVersion: stripeApiVersion,
    });

    const paymentIntent = await stripe.paymentIntents.create({
      amount,
      currency,
      automatic_payment_methods: {enabled: true},
      metadata: {listingId},
    });

    sendJson(res, 200, {
      clientSecret: paymentIntent.client_secret,
      paymentIntentId: paymentIntent.id,
    });
  } catch (error) {
    const message = error && error.message ? error.message : "Payment failed.";
    const statusCode = error && error.statusCode ? error.statusCode : 500;
    sendJson(res, statusCode, {error: message});
  }
};

function setCorsHeaders(res) {
  res.setHeader("Access-Control-Allow-Origin", "*");
  res.setHeader("Access-Control-Allow-Headers", "Content-Type, Authorization");
  res.setHeader("Access-Control-Allow-Methods", "POST, OPTIONS");
}

function sendJson(res, statusCode, body) {
  res.status(statusCode).json(body);
}
