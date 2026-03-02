import Image from "next/image"
import type { DrupalNode } from "next-drupal"
import { formatDate, absoluteUrl } from "@/lib/utils"

interface ArticleProps {
  node: DrupalNode
}

export function Article({ node }: ArticleProps) {
  return (
    <article className="prose lg:prose-lg max-w-none">
      <h1 className="mb-4">{node.title}</h1>
      <div className="mb-8 text-sm text-gray-500">
        {node.uid?.display_name && <span>By {node.uid.display_name}</span>}
        {node.created && <span> — {formatDate(node.created)}</span>}
      </div>
      {node.field_image && (
        <figure className="my-8">
          <Image
            src={absoluteUrl(node.field_image.uri.url)}
            width={768}
            height={480}
            alt={node.field_image.resourceIdObjMeta?.alt ?? node.title}
            className="rounded-lg"
            priority
          />
        </figure>
      )}
      {node.body?.processed && (
        <div dangerouslySetInnerHTML={{ __html: node.body.processed }} />
      )}
    </article>
  )
}
