import { notFound } from "next/navigation"
import type { Metadata } from "next"
import type { DrupalNode } from "next-drupal"
import { drupal } from "@/lib/drupal"
import { Article } from "@/components/drupal/Article"
import { BasicPage } from "@/components/drupal/BasicPage"

type PageProps = {
  params: Promise<{ slug: string[] }>
}

async function getNode(slug: string[]) {
  const path = `/${slug.join("/")}`

  const translatedPath = await drupal.translatePath(path)

  if (!translatedPath) {
    return null
  }

  const type = translatedPath.jsonapi?.resourceName
  const uuid = translatedPath.entity?.uuid

  if (!type || !uuid) {
    return null
  }

  const params: Record<string, string> = {}

  if (type === "node--article") {
    params["include"] = "field_image,uid"
  }

  const resource = await drupal.getResource<DrupalNode>(type, uuid, {
    params,
  })

  return resource
}

export async function generateMetadata({
  params,
}: PageProps): Promise<Metadata> {
  const { slug } = await params
  const node = await getNode(slug)

  if (!node) {
    return {}
  }

  return {
    title: node.title,
  }
}

export default async function Page({ params }: PageProps) {
  const { slug } = await params
  const node = await getNode(slug)

  if (!node) {
    notFound()
  }

  return (
    <>
      {node.type === "node--article" && <Article node={node} />}
      {node.type === "node--page" && <BasicPage node={node} />}
    </>
  )
}
