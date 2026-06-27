const http = require("http");
const { Server } = require("socket.io");
const app = require("./app");
const env = require("./config/env");
const prisma = require("./config/prisma");
const registerSocket = require("./socket");
const { startScheduler } = require("./jobs/scheduler");

const server = http.createServer(app);
const io = new Server(server, {
  cors: {
    origin: env.corsOrigin.includes("*") ? "*" : env.corsOrigin,
    credentials: true,
  },
});

app.set("io", io);
registerSocket(io);
startScheduler(app);

server.listen(env.port, () => {
  console.log(`ChambaYa backend running on http://localhost:${env.port}`);
});

const shutdown = async () => {
  console.log("Shutting down server...");
  await prisma.$disconnect();
  server.close(() => process.exit(0));
};

process.on("SIGINT", shutdown);
process.on("SIGTERM", shutdown);
