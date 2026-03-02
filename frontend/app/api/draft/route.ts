import { drupal } from "@/lib/drupal"
import { enableDraftMode } from "next-drupal/draft"
import type { NextRequest } from "next/server"

export async function GET(request: NextRequest) {
  // next-drupal bundles its own NextRequest type from Next.js 15.
  // Cast to bridge the type mismatch with Next.js 16.
  return enableDraftMode(
    request as unknown as Parameters<typeof enableDraftMode>[0],
    drupal
  )
}
