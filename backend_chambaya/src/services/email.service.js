const { Resend } = require("resend");
const env = require("../config/env");

const resend = env.resendApiKey ? new Resend(env.resendApiKey) : null;

const sendEmail = async ({ to, subject, html, text }) => {
  if (!resend) {
    console.warn("[email] RESEND_API_KEY is not configured. Email skipped:", subject);
    return null;
  }

  return resend.emails.send({
    from: env.resendFromEmail,
    to,
    subject,
    html,
    text,
  });
};

const emailLayout = (title, content) => `
<!DOCTYPE html>
<html>
<head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"></head>
<body style="margin:0;padding:0;background-color:#F7F8F5;font-family:-apple-system,BlinkMacSystemFont,'Segoe UI',Roboto,sans-serif">
<table role="presentation" width="100%" cellpadding="0" cellspacing="0">
<tr><td style="padding:40px 16px">
<table role="presentation" width="100%" max-width="560" cellpadding="0" cellspacing="0" style="margin:0 auto;background:#ffffff;border-radius:12px;overflow:hidden">
<tr><td style="padding:32px 24px 16px;text-align:center;background:#1F7A5A">
<h1 style="margin:0;color:#ffffff;font-size:22px;font-weight:700">ChambaYa</h1>
<p style="margin:4px 0 0;color:#d4edda;font-size:14px">Encuentra al profesional ideal</p>
</td></tr>
<tr><td style="padding:24px 24px 8px">
<h2 style="margin:0 0 16px;color:#1a1a1a;font-size:18px">${title}</h2>
${content}
</td></tr>
<tr><td style="padding:16px 24px 24px;text-align:center;border-top:1px solid #e8e8e8">
<p style="margin:0;color:#888;font-size:12px">ChambaYa &copy; ${new Date().getFullYear()} &middot; Hecho en Arequipa, Peru</p>
</td></tr>
</table>
</td></tr>
</table>
</body>
</html>`;

const sendWelcomeEmail = (user) =>
  sendEmail({
    to: user.email,
    subject: "Bienvenido a ChambaYa",
    html: emailLayout(
      "Bienvenido a ChambaYa",
      `<p style="margin:0 0 16px;color:#444;font-size:15px;line-height:1.5">Hola <strong>${user.name}</strong>,</p>
       <p style="margin:0 0 16px;color:#444;font-size:15px;line-height:1.5">Tu cuenta ha sido creada exitosamente. Ya puedes empezar a buscar trabajo o contratar profesionales en Arequipa.</p>
       <p style="margin:0;color:#444;font-size:15px;line-height:1.5">No olvides verificar tu correo para acceder a todas las funciones.</p>`
    ),
    text: `Hola ${user.name}, tu cuenta en ChambaYa ya esta lista. Bienvenido!`,
  });

const sendEmailVerificationEmail = (user, token) =>
  sendEmail({
    to: user.email,
    subject: "Verifica tu correo en ChambaYa",
    html: emailLayout(
      "Verifica tu correo",
      `<p style="margin:0 0 16px;color:#444;font-size:15px;line-height:1.5">Hola <strong>${user.name}</strong>,</p>
       <p style="margin:0 0 16px;color:#444;font-size:15px;line-height:1.5">Usa el siguiente codigo para verificar tu direccion de correo:</p>
       <div style="background:#f0fdf4;border:2px dashed #1F7A5A;border-radius:8px;padding:16px;text-align:center;margin:0 0 16px">
         <span style="font-size:24px;font-weight:700;color:#1F7A5A;letter-spacing:4px;font-family:monospace">${token}</span>
       </div>
       <p style="margin:0;color:#888;font-size:13px">Este codigo expira en 24 horas.</p>`
    ),
    text: `Hola ${user.name}, verifica tu correo usando este codigo: ${token}`,
  });

const sendPasswordResetEmail = (user, token) =>
  sendEmail({
    to: user.email,
    subject: "Recupera tu contrasena de ChambaYa",
    html: emailLayout(
      "Recuperacion de contrasena",
      `<p style="margin:0 0 16px;color:#444;font-size:15px;line-height:1.5">Hola <strong>${user.name}</strong>,</p>
       <p style="margin:0 0 16px;color:#444;font-size:15px;line-height:1.5">Recibimos una solicitud para restablecer tu contrasena. Usa el siguiente codigo:</p>
       <div style="background:#fff3e0;border:2px dashed #e65100;border-radius:8px;padding:16px;text-align:center;margin:0 0 16px">
         <span style="font-size:24px;font-weight:700;color:#e65100;letter-spacing:4px;font-family:monospace">${token}</span>
       </div>
       <p style="margin:0;color:#888;font-size:13px">Este codigo expira en 1 hora. Si no solicitaste este cambio, ignora este mensaje.</p>`
    ),
    text: `Hola ${user.name}, usa este codigo para restablecer tu contrasena: ${token}`,
  });

const sendPremiumActivatedEmail = (user, endsAt) =>
  sendEmail({
    to: user.email,
    subject: "Premium activado en ChambaYa",
    html: emailLayout(
      "Premium activado",
      `<p style="margin:0 0 16px;color:#444;font-size:15px;line-height:1.5">Hola <strong>${user.name}</strong>,</p>
       <p style="margin:0 0 16px;color:#444;font-size:15px;line-height:1.5">Felicidades, tu plan <strong>ChambaYa Premium</strong> esta activo.</p>
       <p style="margin:0 0 16px;color:#444;font-size:15px;line-height:1.5">Beneficios incluidos:</p>
       <ul style="color:#444;font-size:15px;line-height:1.8;padding-left:20px">
         <li>Mayor visibilidad en busquedas</li>
         <li>Destacado como profesional premium</li>
         <li>Acceso prioritario a nuevos trabajos</li>
       </ul>
       <p style="margin:0;color:#888;font-size:14px">Vigente hasta: <strong>${endsAt.toLocaleDateString("es-PE")}</strong></p>`
    ),
    text: `Hola ${user.name}, tu premium esta activo hasta ${endsAt.toLocaleDateString("es-PE")}.`,
  });

module.exports = {
  sendEmail,
  sendWelcomeEmail,
  sendEmailVerificationEmail,
  sendPasswordResetEmail,
  sendPremiumActivatedEmail,
};
