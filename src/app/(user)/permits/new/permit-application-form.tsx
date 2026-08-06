"use client";

import { useState } from "react";
import { useRouter } from "next/navigation";
import { useForm, Controller } from "react-hook-form";
import { zodResolver } from "@hookform/resolvers/zod";
import { toast } from "sonner";

import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { Label } from "@/components/ui/label";
import { Separator } from "@/components/ui/separator";
import {
  Select,
  SelectContent,
  SelectItem,
  SelectTrigger,
  SelectValue,
} from "@/components/ui/select";
import {
  permitApplicationSchema,
  type PermitApplicationInput,
} from "@/lib/validations/permit";
import { applyForPermit } from "@/lib/actions/permits";

export function PermitApplicationForm({
  renewablePermits,
}: {
  renewablePermits: { permitId: string; label: string }[];
}) {
  const router = useRouter();
  const [submitting, setSubmitting] = useState(false);

  const {
    register,
    handleSubmit,
    control,
    watch,
    formState: { errors },
  } = useForm<PermitApplicationInput>({
    resolver: zodResolver(permitApplicationSchema),
    defaultValues: { registrationType: "New" },
  });

  const registrationType = watch("registrationType");

  async function onSubmit(data: PermitApplicationInput) {
    setSubmitting(true);
    const result = await applyForPermit(data);
    setSubmitting(false);

    if (!result.success) {
      toast.error(result.error);
      return;
    }

    toast.success("Application submitted. PAMO staff will review it shortly.");
    router.push(`/permits/${result.permitId}`);
  }

  return (
    <form onSubmit={handleSubmit(onSubmit)} className="flex flex-col gap-5">
      <div className="flex flex-col gap-1.5">
        <Label htmlFor="registrationType">Application type</Label>
        <Controller
          name="registrationType"
          control={control}
          render={({ field }) => (
            <Select value={field.value} onValueChange={field.onChange}>
              <SelectTrigger id="registrationType" className="w-full">
                <SelectValue placeholder="Select type" />
              </SelectTrigger>
              <SelectContent>
                <SelectItem value="New">New registration</SelectItem>
                <SelectItem value="Renewal">Renewal</SelectItem>
              </SelectContent>
            </Select>
          )}
        />
      </div>

      {registrationType === "Renewal" && (
        <div className="flex flex-col gap-1.5">
          <Label htmlFor="renewingPermitId">Permit to renew</Label>
          <Controller
            name="renewingPermitId"
            control={control}
            render={({ field }) => (
              <Select value={field.value} onValueChange={field.onChange}>
                <SelectTrigger id="renewingPermitId" className="w-full">
                  <SelectValue placeholder="Select a permit" />
                </SelectTrigger>
                <SelectContent>
                  {renewablePermits.map((p) => (
                    <SelectItem key={p.permitId} value={p.permitId}>
                      {p.label}
                    </SelectItem>
                  ))}
                </SelectContent>
              </Select>
            )}
          />
          {renewablePermits.length === 0 && (
            <p className="text-sm text-muted-foreground">
              You have no approved permits eligible for renewal.
            </p>
          )}
          {errors.renewingPermitId && (
            <p className="text-sm text-destructive">
              {errors.renewingPermitId.message}
            </p>
          )}
        </div>
      )}

      <Separator />
      <p className="text-sm font-medium">Vessel details</p>

      <div className="grid grid-cols-2 gap-4">
        <div className="flex flex-col gap-1.5">
          <Label htmlFor="vesselType">Vessel type</Label>
          <Input id="vesselType" {...register("vesselType")} />
          {errors.vesselType && (
            <p className="text-sm text-destructive">{errors.vesselType.message}</p>
          )}
        </div>
        <div className="flex flex-col gap-1.5">
          <Label htmlFor="vesselUse">Vessel use</Label>
          <Input id="vesselUse" {...register("vesselUse")} />
          {errors.vesselUse && (
            <p className="text-sm text-destructive">{errors.vesselUse.message}</p>
          )}
        </div>
      </div>

      <div className="grid grid-cols-2 gap-4">
        <div className="flex flex-col gap-1.5">
          <Label htmlFor="vesselMaterial">Vessel material</Label>
          <Input id="vesselMaterial" {...register("vesselMaterial")} />
          {errors.vesselMaterial && (
            <p className="text-sm text-destructive">
              {errors.vesselMaterial.message}
            </p>
          )}
        </div>
        <div className="flex flex-col gap-1.5">
          <Label htmlFor="fishingGearUsed">Fishing gear used</Label>
          <Input id="fishingGearUsed" {...register("fishingGearUsed")} />
          {errors.fishingGearUsed && (
            <p className="text-sm text-destructive">
              {errors.fishingGearUsed.message}
            </p>
          )}
        </div>
      </div>

      <div className="grid grid-cols-2 gap-4">
        <div className="flex flex-col gap-1.5">
          <Label htmlFor="vesselLength">Length (m)</Label>
          <Input id="vesselLength" {...register("vesselLength")} />
          {errors.vesselLength && (
            <p className="text-sm text-destructive">{errors.vesselLength.message}</p>
          )}
        </div>
        <div className="flex flex-col gap-1.5">
          <Label htmlFor="vesselBreadth">Breadth (m)</Label>
          <Input id="vesselBreadth" {...register("vesselBreadth")} />
          {errors.vesselBreadth && (
            <p className="text-sm text-destructive">{errors.vesselBreadth.message}</p>
          )}
        </div>
      </div>

      <div className="grid grid-cols-2 gap-4">
        <div className="flex flex-col gap-1.5">
          <Label htmlFor="grossTonnage">Gross tonnage</Label>
          <Input id="grossTonnage" {...register("grossTonnage")} />
          {errors.grossTonnage && (
            <p className="text-sm text-destructive">{errors.grossTonnage.message}</p>
          )}
        </div>
        <div className="flex flex-col gap-1.5">
          <Label htmlFor="netTonnage">Net tonnage</Label>
          <Input id="netTonnage" {...register("netTonnage")} />
          {errors.netTonnage && (
            <p className="text-sm text-destructive">{errors.netTonnage.message}</p>
          )}
        </div>
      </div>

      <div className="grid grid-cols-2 gap-4">
        <div className="flex flex-col gap-1.5">
          <Label htmlFor="horsepower">Horsepower</Label>
          <Input id="horsepower" {...register("horsepower")} />
          {errors.horsepower && (
            <p className="text-sm text-destructive">{errors.horsepower.message}</p>
          )}
        </div>
        <div className="flex flex-col gap-1.5">
          <Label htmlFor="speed">Speed (knots)</Label>
          <Input id="speed" {...register("speed")} />
          {errors.speed && (
            <p className="text-sm text-destructive">{errors.speed.message}</p>
          )}
        </div>
      </div>

      <div className="grid grid-cols-2 gap-4">
        <div className="flex flex-col gap-1.5">
          <Label htmlFor="engineMake">Engine make (optional)</Label>
          <Input id="engineMake" {...register("engineMake")} />
        </div>
        <div className="flex flex-col gap-1.5">
          <Label htmlFor="serialNumber">Serial number (optional)</Label>
          <Input id="serialNumber" {...register("serialNumber")} />
        </div>
      </div>

      <Separator />
      <p className="text-sm font-medium">Existing coastguard/MARINA registration (if any)</p>

      <div className="grid grid-cols-2 gap-4">
        <div className="flex flex-col gap-1.5">
          <Label htmlFor="coastguardNum">Coastguard registration no.</Label>
          <Input id="coastguardNum" {...register("coastguardNum")} />
        </div>
        <div className="flex flex-col gap-1.5">
          <Label htmlFor="currentRegIssuedAt">Issued at</Label>
          <Input id="currentRegIssuedAt" {...register("currentRegIssuedAt")} />
        </div>
      </div>

      <div className="grid grid-cols-2 gap-4">
        <div className="flex flex-col gap-1.5">
          <Label htmlFor="currentRegDate">Registration date</Label>
          <Input id="currentRegDate" type="date" {...register("currentRegDate")} />
        </div>
        <div className="flex flex-col gap-1.5">
          <Label htmlFor="currentRegExpiry">Expiry date</Label>
          <Input id="currentRegExpiry" type="date" {...register("currentRegExpiry")} />
        </div>
      </div>

      <Separator />
      <p className="text-sm font-medium">Emergency contact person</p>

      <div className="grid grid-cols-2 gap-4">
        <div className="flex flex-col gap-1.5">
          <Label htmlFor="contactPersonName">Full name</Label>
          <Input id="contactPersonName" {...register("contactPersonName")} />
          {errors.contactPersonName && (
            <p className="text-sm text-destructive">
              {errors.contactPersonName.message}
            </p>
          )}
        </div>
        <div className="flex flex-col gap-1.5">
          <Label htmlFor="contactPersonRelationship">Relationship</Label>
          <Input
            id="contactPersonRelationship"
            {...register("contactPersonRelationship")}
          />
          {errors.contactPersonRelationship && (
            <p className="text-sm text-destructive">
              {errors.contactPersonRelationship.message}
            </p>
          )}
        </div>
      </div>

      <div className="flex flex-col gap-1.5">
        <Label htmlFor="contactPersonMobile">Mobile number</Label>
        <Input id="contactPersonMobile" {...register("contactPersonMobile")} />
        {errors.contactPersonMobile && (
          <p className="text-sm text-destructive">
            {errors.contactPersonMobile.message}
          </p>
        )}
      </div>

      <Button type="submit" disabled={submitting} className="mt-2 w-full">
        {submitting ? "Submitting..." : "Submit application"}
      </Button>
    </form>
  );
}
