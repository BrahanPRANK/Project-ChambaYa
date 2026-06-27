const express = require("express");
const cors = require("cors");
const helmet = require("helmet");
const morgan = require("morgan");
const rateLimit = require("express-rate-limit");
const env = require("./config/env");
const routes = require("./routes");
const notFound = require("./middlewares/notFound");
const errorHandler = require("./middlewares/errorHandler");
const premiumController = require("./modules/premium/premium.controller");

const app = express();

app.use(helmet());
app.use(
  cors({
    origin: (origin, callback) => {
      if (!origin || env.corsOrigin.includes("*") || env.corsOrigin.includes(origin)) {
        return callback(null, true);
      }

      return callback(new Error("Not allowed by CORS"));
    },
    credentials: true,
  })
);
app.post("/api/premium/webhook", express.raw({ type: "application/json" }), premiumController.stripeWebhook);
app.use(express.json({ limit: "2mb" }));
app.use(express.urlencoded({ extended: true }));
app.use(morgan(env.nodeEnv === "development" ? "dev" : "combined"));
app.use(
  rateLimit({
    windowMs: 15 * 60 * 1000,
    limit: env.nodeEnv === "development" ? 2000 : 300,
    standardHeaders: true,
    legacyHeaders: false,
  })
);

app.use("/api", routes);
app.use(notFound);
app.use(errorHandler);

module.exports = app;
