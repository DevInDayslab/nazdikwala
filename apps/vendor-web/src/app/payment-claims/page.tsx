import { redirect } from "next/navigation";

export default function PaymentClaimsRedirect() {
  redirect("/orders");
}
