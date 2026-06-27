const Stripe = require("stripe");
const env = require("../config/env");
const ApiError = require("../utils/ApiError");

const stripe = env.stripeSecretKey ? new Stripe(env.stripeSecretKey) : null;

const getStripe = () => {
  if (!stripe) throw new ApiError(500, "Stripe is not configured");
  return stripe;
};

const createPremiumCheckoutSession = async ({ user, paymentId, amount }) => {
  const client = getStripe();
  const unitAmount = Math.round(Number(amount) * 100);

  return client.checkout.sessions.create({
    mode: "payment",
    payment_method_types: ["card"],
    customer_email: user.email,
    line_items: [
      {
        price_data: {
          currency: "pen",
          product_data: {
            name: "ChambaYa Premium 30 dias",
          },
          unit_amount: unitAmount,
        },
        quantity: 1,
      },
    ],
    metadata: {
      userId: user.id,
      paymentId,
      product: "provider_premium_30_days",
    },
    success_url: `${env.appUrl}/api/premium/success?session_id={CHECKOUT_SESSION_ID}`,
    cancel_url: `${env.appUrl}/api/premium/cancel`,
  });
};

const constructWebhookEvent = (rawBody, signature) => {
  const client = getStripe();

  if (!env.stripeWebhookSecret) {
    throw new ApiError(500, "Stripe webhook secret is not configured");
  }

  return client.webhooks.constructEvent(rawBody, signature, env.stripeWebhookSecret);
};

const retrieveCheckoutSession = async (sessionId) => {
  const client = getStripe();

  return client.checkout.sessions.retrieve(sessionId);
};

module.exports = {
  getStripe,
  createPremiumCheckoutSession,
  constructWebhookEvent,
  retrieveCheckoutSession,
};
