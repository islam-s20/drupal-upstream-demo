import { NextDrupal } from "next-drupal"

const baseUrl = process.env.NEXT_PUBLIC_DRUPAL_BASE_URL

if (!baseUrl) {
  throw new Error(
    "NEXT_PUBLIC_DRUPAL_BASE_URL is not set. " +
      "Copy .env.example to .env.local and configure it."
  )
}

const clientId = process.env.DRUPAL_CLIENT_ID
const clientSecret = process.env.DRUPAL_CLIENT_SECRET

export const drupal = new NextDrupal(baseUrl, {
  // OAuth authentication for draft mode and authenticated requests.
  // Only configure auth if credentials are provided.
  ...(clientId && clientSecret
    ? {
        auth: {
          clientId,
          clientSecret,
        },
      }
    : {}),
})
