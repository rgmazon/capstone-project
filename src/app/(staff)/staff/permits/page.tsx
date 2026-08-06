import Link from "next/link";
import { listPermitsForStaff } from "@/lib/permits";
import { Badge } from "@/components/ui/badge";
import { permitStatusVariant } from "@/lib/permit-ui";
import {
  Table,
  TableHeader,
  TableBody,
  TableRow,
  TableHead,
  TableCell,
} from "@/components/ui/table";

export const dynamic = "force-dynamic";

export default async function StaffPermitsPage() {
  const permits = await listPermitsForStaff();

  return (
    <main className="mx-auto max-w-5xl p-8">
      <h1 className="mb-1 text-2xl font-semibold">Permit applications</h1>
      <p className="mb-6 text-sm text-muted-foreground">
        Review and decide on fishing permit registrations and renewals.
      </p>

      <div className="rounded-lg border">
        <Table>
          <TableHeader>
            <TableRow>
              <TableHead>Applicant</TableHead>
              <TableHead>Type</TableHead>
              <TableHead>Vessel</TableHead>
              <TableHead>Applied</TableHead>
              <TableHead>Status</TableHead>
              <TableHead />
            </TableRow>
          </TableHeader>
          <TableBody>
            {permits.length === 0 && (
              <TableRow>
                <TableCell colSpan={6} className="text-center text-muted-foreground">
                  No permit applications yet.
                </TableCell>
              </TableRow>
            )}
            {permits.map((permit) => (
              <TableRow key={String(permit.permitId)}>
                <TableCell>
                  {permit.fname} {permit.lname}
                  <span className="block text-xs text-muted-foreground">
                    {permit.applicant.username}
                  </span>
                </TableCell>
                <TableCell>{permit.regType}</TableCell>
                <TableCell>{permit.vesselType}</TableCell>
                <TableCell>{permit.appliedAt.toLocaleDateString()}</TableCell>
                <TableCell>
                  <Badge variant={permitStatusVariant(permit.status)}>
                    {permit.status}
                  </Badge>
                </TableCell>
                <TableCell>
                  <Link
                    href={`/staff/permits/${permit.permitId}`}
                    className="text-primary hover:underline"
                  >
                    View
                  </Link>
                </TableCell>
              </TableRow>
            ))}
          </TableBody>
        </Table>
      </div>
    </main>
  );
}
