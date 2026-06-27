import "./globals.css";

export const metadata = {
  title: "ChambaYa Web",
  description: "Cliente web de ChambaYa para trabajos, proveedores, mensajes y avisos.",
};

export default function RootLayout({ children }) {
  return (
    <html lang="es">
      <body>{children}</body>
    </html>
  );
}
