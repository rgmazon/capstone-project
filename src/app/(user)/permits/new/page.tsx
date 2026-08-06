import { auth } from "@/lib/auth";
import { listRenewablePermits } from "@/lib/permits";
import { Card, CardHeader, CardTitle, CardDescription, CardContent } from "@/components/ui/card";
import { PermitApplicationForm } from "./permit-application-form";

export const dynamic = "force-dynamic";

export default async function NewPermitApplicationPage() {
  const session = await auth();
  const renewablePermits = await listRenewablePermits(BigInt(session!.user.id));

  return (
    <main className="mx-auto max-w-2xl p-8">
      <Card>
        <CardHeader>
          <CardTitle className="text-xl">Apply for a fishing permit</CardTitle>
          <CardDescription>
            Register a new vessel or renew an existing permit. Your application
            will be reviewed by PAMO staff.
          </CardDescription>
        </CardHeader>
        <CardContent>
          <PermitApplicationForm
            renewablePermits={renewablePermits.map((p) => ({
              permitId: String(p.permitId),
              label: p.permitNum ?? `${p.vesselType} (${p.regType})`,
            }))}
          />
        </CardContent>
      </Card>
    </main>
  );
}
