import { revalidatePath } from "next/cache"
import { NextRequest, NextResponse } from "next/server"

export async function POST(request: NextRequest) {
  const secret = request.nextUrl.searchParams.get("secret")

  if (secret !== process.env.DRUPAL_REVALIDATE_SECRET) {
    return NextResponse.json({ message: "Invalid secret." }, { status: 401 })
  }

  const body = (await request.json()) as { path?: string }

  if (!body?.path) {
    return NextResponse.json(
      { message: "Missing path parameter." },
      { status: 400 }
    )
  }

  revalidatePath(body.path)

  return NextResponse.json({ revalidated: true, path: body.path })
}
