"use client";

import { useState } from "react";
import { useRouter } from "next/navigation";
import { toast } from "sonner";
import { Button } from "@/components/ui/button";
import { approvePermit, declinePermit } from "@/lib/actions/permits";

export function DecisionButtons({ permitId }: { permitId: string }) {
  const router = useRouter();
  const [pending, setPending] = useState<"approve" | "decline" | null>(null);

  async function handle(action: "approve" | "decline") {
    setPending(action);
    const result =
      action === "approve"
        ? await approvePermit({ permitId })
        : await declinePermit({ permitId });
    setPending(null);

    if (!result.success) {
      toast.error(result.error);
      return;
    }

    toast.success(action === "approve" ? "Permit approved." : "Permit declined.");
    router.refresh();
  }

  return (
    <div className="flex gap-2">
      <Button
        variant="destructive"
        disabled={pending !== null}
        onClick={() => handle("decline")}
      >
        {pending === "decline" ? "Declining..." : "Decline"}
      </Button>
      <Button disabled={pending !== null} onClick={() => handle("approve")}>
        {pending === "approve" ? "Approving..." : "Approve"}
      </Button>
    </div>
  );
}
