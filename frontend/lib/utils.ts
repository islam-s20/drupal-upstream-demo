import type { DrupalNode } from "next-drupal"

/**
 * Format a Drupal timestamp into a human-readable date string.
 */
export function formatDate(input: string): string {
  const date = new Date(input)
  return date.toLocaleDateString("en-US", {
    month: "long",
    day: "numeric",
    year: "numeric",
  })
}

/**
 * Build the absolute URL for a Drupal node path.
 */
export function absoluteUrl(input: string): string {
  return `${process.env.NEXT_PUBLIC_DRUPAL_BASE_URL}${input}`
}

/**
 * Get a summary/teaser from a node body field.
 */
export function getNodeExcerpt(node: DrupalNode, maxLength = 200): string {
  const body = node.body?.processed ?? node.body?.value ?? ""
  const stripped = body.replace(/<[^>]*>/g, "")
  if (stripped.length <= maxLength) return stripped
  return stripped.slice(0, maxLength).trimEnd() + "..."
}
