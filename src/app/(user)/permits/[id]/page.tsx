import { notFound } from "next/navigation";
import { auth } from "@/lib/auth";
import { getOwnedPermit } from "@/lib/permits";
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

function DetailRow({ label, value }: { label: string; value: React.ReactNode }) {
  return (
    <div className="flex justify-between border-b py-2 text-sm last:border-0">
      <span className="text-muted-foreground">{label}</span>
      <span className="font-medium">{value ?? "—"}</span>
    </div>
  );
}

export default async function PermitDetailPage({
  params,
}: {
  params: Promise<{ id: string }>;
}) {
  const { id } = await params;
  const session = await auth();

  let permitId: bigint;
  try {
    permitId = BigInt(id);
  } catch {
    notFound();
  }

  const permit = await getOwnedPermit(BigInt(session!.user.id), permitId);
  if (!permit) notFound();

  return (
    <main className="mx-auto max-w-2xl p-8">
      <Card>
        <CardHeader className="flex flex-row items-start justify-between">
          <div>
            <CardTitle className="text-xl">
              {permit.permitNum ?? `${permit.regType} application`}
            </CardTitle>
            <CardDescription>
              Applied {permit.appliedAt.toLocaleDateString()}
            </CardDescription>
          </div>
          <Badge variant={permitStatusVariant(permit.status)}>{permit.status}</Badge>
        </CardHeader>
        <CardContent className="flex flex-col">
          <DetailRow label="Application type" value={permit.regType} />
          <DetailRow label="Vessel type" value={permit.vesselType} />
          <DetailRow label="Vessel use" value={permit.vesselUse} />
          <DetailRow label="Vessel material" value={permit.vesselMaterial} />
          <DetailRow label="Fishing gear" value={permit.fishingGear} />
          <DetailRow
            label="Dimensions"
            value={
              permit.vesselLengthM || permit.vesselBreadthM
                ? `${permit.vesselLengthM ?? "—"}m x ${permit.vesselBreadthM ?? "—"}m`
                : undefined
            }
          />
          <DetailRow label="Gross tonnage" value={permit.grossTonnage?.toString()} />
          <DetailRow label="Net tonnage" value={permit.netTonnage?.toString()} />
          <DetailRow label="Horsepower" value={permit.horsepower?.toString()} />
          <DetailRow
            label="Contact person"
            value={`${permit.contactPerson} (${permit.contactRelationship})`}
          />
          <DetailRow label="Contact mobile" value={permit.contactMobile} />
          {permit.status === "Approved" && (
            <>
              <DetailRow
                label="Valid from"
                value={permit.currentRegDate?.toLocaleDateString()}
              />
              <DetailRow
                label="Valid until"
                value={permit.currentRegExpiry?.toLocaleDateString()}
              />
            </>
          )}
        </CardContent>
      </Card>
    </main>
  );
}
