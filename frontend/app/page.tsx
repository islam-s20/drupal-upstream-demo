import type { Metadata } from "next"
import type { DrupalNode } from "next-drupal"
import { drupal } from "@/lib/drupal"
import { ArticleTeaser } from "@/components/drupal/ArticleTeaser"

export const metadata: Metadata = {
  description:
    "A Next.js headless frontend powered by Drupal 11 on Pantheon Custom Upstreams.",
}

export default async function Home() {
  const articles = await drupal.getResourceCollection<DrupalNode[]>(
    "node--article",
    {
      params: {
        "filter[status]": 1,
        "fields[node--article]":
          "title,path,field_image,uid,created,body",
        include: "field_image,uid",
        sort: "-created",
      },
    }
  )

  return (
    <>
      <h1 className="mb-10 text-5xl font-black">Latest Articles</h1>
      {articles?.length ? (
        <div className="space-y-16">
          {articles.map((article) => (
            <ArticleTeaser key={article.id} node={article} />
          ))}
        </div>
      ) : (
        <p className="py-4 text-gray-500">No articles found.</p>
      )}
    </>
  )
}
