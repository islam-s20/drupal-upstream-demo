import { draftMode } from "next/headers"

export async function DraftAlert() {
  const { isEnabled } = await draftMode()

  if (!isEnabled) {
    return null
  }

  return (
    <div className="bg-yellow-100 border-b border-yellow-300 px-4 py-2 text-center text-sm text-yellow-800">
      Draft mode is enabled.{" "}
      {/* eslint-disable-next-line @next/next/no-html-link-for-pages -- API route requires full navigation, not client-side routing */}
      <a href="/api/disable-draft" className="underline font-medium">
        Disable
      </a>
    </div>
  )
}
