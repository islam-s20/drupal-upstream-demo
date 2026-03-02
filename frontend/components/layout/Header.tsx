import Link from "next/link"

export function Header() {
  return (
    <header className="flex items-center justify-between py-6 border-b">
      <Link href="/" className="text-xl font-bold hover:opacity-80">
        Pantheon Demo
      </Link>
      <nav className="flex gap-6 text-sm">
        <Link href="/" className="hover:underline">
          Home
        </Link>
      </nav>
    </header>
  )
}
