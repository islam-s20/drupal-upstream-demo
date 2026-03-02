import { NextResponse } from "next/server"
import { cookies } from "next/headers"

export async function GET() {
  const cookieStore = await cookies()
  cookieStore.delete("__prerender_bypass")

  return NextResponse.json({ status: "Draft mode disabled." })
}
