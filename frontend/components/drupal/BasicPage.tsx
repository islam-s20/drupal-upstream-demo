import type { DrupalNode } from "next-drupal"

interface BasicPageProps {
  node: DrupalNode
}

export function BasicPage({ node }: BasicPageProps) {
  return (
    <article className="prose lg:prose-lg max-w-none">
      <h1>{node.title}</h1>
      {node.body?.processed && (
        <div dangerouslySetInnerHTML={{ __html: node.body.processed }} />
      )}
    </article>
  )
}
