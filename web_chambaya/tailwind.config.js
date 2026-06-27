/** @type {import('tailwindcss').Config} */
module.exports = {
  content: ["./app/**/*.{js,jsx}", "./components/**/*.{js,jsx}"],
  theme: {
    extend: {
      colors: {
        brand: {
          50: "#EAF3FF",
          100: "#D4E9FF",
          500: "#0A66C2",
          600: "#0758AA",
          700: "#064A8F",
        },
        canvas: "#F4F2EE",
        ink: "#202124",
      },
      boxShadow: {
        soft: "0 8px 28px rgba(15, 23, 42, 0.08)",
      },
    },
  },
  plugins: [],
};
