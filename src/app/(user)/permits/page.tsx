import Link from "next/link";
import { auth } from "@/lib/auth";
import { listPermitsForUser } from "@/lib/permits";
import { Button } from "@/components/ui/button";
import { Badge } from "@/components/ui/badge";
import { permitStatusVariant } from "@/lib/permit-ui";
import {
  Card,
  CardHeader,
  CardTitle,
  CardDescription,
  CardContent,
} from "@/components/ui/card";

export const dynamic = "force-dynamic";

export default async function MyPermitsPage() {
  const session = await auth();
  const permits = await listPermitsForUser(BigInt(session!.user.id));

  return (
    <main className="mx-auto max-w-3xl p-8">
      <div className="mb-6 flex items-center justify-between">
        <div>
          <h1 className="text-2xl font-semibold">My Permits</h1>
          <p className="text-sm text-muted-foreground">
            Track your fishing permit applications and renewals.
          </p>
        </div>
        <Button render={<Link href="/permits/new" />}>Apply</Button>
      </div>

      {permits.length === 0 ? (
        <Card>
          <CardHeader>
            <CardTitle>No permits yet</CardTitle>
            <CardDescription>
              You haven&apos;t applied for a fishing permit. Get started below.
            </CardDescription>
          </CardHeader>
          <CardContent>
            <Button render={<Link href="/permits/new" />}>
              Apply for a permit
            </Button>
          </CardContent>
        </Card>
      ) : (
        <div className="flex flex-col gap-3">
          {permits.map((permit) => (
            <Link key={String(permit.permitId)} href={`/permits/${permit.permitId}`}>
              <Card className="transition-colors hover:bg-muted/40">
                <CardContent className="flex items-center justify-between">
                  <div>
                    <p className="font-medium">
                      {permit.permitNum ?? `${permit.regType} application`}
                    </p>
                    <p className="text-sm text-muted-foreground">
                      {permit.vesselType} &middot; Applied{" "}
                      {permit.appliedAt.toLocaleDateString()}
                    </p>
                  </div>
                  <Badge variant={permitStatusVariant(permit.status)}>
                    {permit.status}
                  </Badge>
                </CardContent>
              </Card>
            </Link>
          ))}
        </div>
      )}
    </main>
  );
}
