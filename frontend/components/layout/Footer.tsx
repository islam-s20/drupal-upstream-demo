export function Footer() {
  return (
    <footer className="border-t py-6 text-center text-sm text-gray-500">
      <p>
        Powered by{" "}
        <a
          href="https://www.drupal.org"
          className="underline"
          target="_blank"
          rel="noopener noreferrer"
        >
          Drupal 11
        </a>
        {" + "}
        <a
          href="https://nextjs.org"
          className="underline"
          target="_blank"
          rel="noopener noreferrer"
        >
          Next.js
        </a>
        {" on "}
        <a
          href="https://pantheon.io"
          className="underline"
          target="_blank"
          rel="noopener noreferrer"
        >
          Pantheon
        </a>
      </p>
    </footer>
  )
}
