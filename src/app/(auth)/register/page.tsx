import Link from "next/link";
import {
  Card,
  CardHeader,
  CardTitle,
  CardDescription,
  CardContent,
  CardFooter,
} from "@/components/ui/card";
import { prisma } from "@/lib/prisma";
import { RegisterForm } from "./register-form";

export const dynamic = "force-dynamic";

export default async function RegisterPage() {
  const [municipalities, barangays] = await Promise.all([
    prisma.municipality.findMany({ orderBy: { name: "asc" } }),
    prisma.barangay.findMany({ orderBy: { name: "asc" } }),
  ]);

  return (
    <Card>
      <CardHeader>
        <CardTitle className="text-xl">Create an account</CardTitle>
        <CardDescription>
          Register to apply for fishing permits and report sightings.
        </CardDescription>
      </CardHeader>
      <CardContent>
        <RegisterForm
          municipalities={municipalities.map((m) => ({ code: m.code, name: m.name }))}
          barangays={barangays.map((b) => ({
            barangayId: b.barangayId,
            municipalityCode: b.municipalityCode,
            name: b.name,
          }))}
        />
      </CardContent>
      <CardFooter className="flex flex-col items-stretch gap-2 bg-transparent p-0 pt-4">
        <p className="text-center text-sm text-muted-foreground">
          Already have an account?{" "}
          <Link href="/login" className="text-foreground hover:underline">
            Log in
          </Link>
        </p>
      </CardFooter>
    </Card>
  );
}
