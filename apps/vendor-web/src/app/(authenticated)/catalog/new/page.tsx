import { redirect } from "next/navigation";

export default function NewCatalogPage() {
  redirect("/catalog?add=item");
}
