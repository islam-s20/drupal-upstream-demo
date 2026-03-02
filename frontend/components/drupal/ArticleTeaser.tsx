import Link from "next/link"
import Image from "next/image"
import type { DrupalNode } from "next-drupal"
import { formatDate, absoluteUrl, getNodeExcerpt } from "@/lib/utils"

interface ArticleTeaserProps {
  node: DrupalNode
}

export function ArticleTeaser({ node }: ArticleTeaserProps) {
  return (
    <article className="flex flex-col gap-4">
      {node.field_image && (
        <Link href={node.path?.alias ?? `/node/${node.drupal_internal__nid}`}>
          <Image
            src={absoluteUrl(node.field_image.uri.url)}
            width={768}
            height={400}
            alt={node.field_image.resourceIdObjMeta?.alt ?? node.title}
            className="rounded-lg object-cover"
          />
        </Link>
      )}
      <h2 className="text-2xl font-bold">
        <Link
          href={node.path?.alias ?? `/node/${node.drupal_internal__nid}`}
          className="hover:underline"
        >
          {node.title}
        </Link>
      </h2>
      <div className="text-sm text-gray-500">
        {node.uid?.display_name && <span>{node.uid.display_name}</span>}
        {node.created && <span> — {formatDate(node.created)}</span>}
      </div>
      {node.body && (
        <p className="text-gray-600">{getNodeExcerpt(node)}</p>
      )}
    </article>
  )
}
