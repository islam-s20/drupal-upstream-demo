import type { NextConfig } from "next"

const isDev = process.env.NODE_ENV === "development"

const nextConfig: NextConfig = {
  images: {
    remotePatterns: [
      {
        protocol: "https",
        hostname: process.env.NEXT_IMAGE_DOMAIN ?? "**.pantheonsite.io",
        pathname: "/sites/default/files/**",
      },
    ],
    // DDEV resolves to 127.0.0.1 — Next.js blocks image optimization for
    // private IPs by default. Allow it in local development only.
    dangerouslyAllowLocalIP: isDev,
  },
}

export default nextConfig
