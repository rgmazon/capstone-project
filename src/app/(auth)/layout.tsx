import Link from "next/link";

export default function AuthLayout({
  children,
}: Readonly<{ children: React.ReactNode }>) {
  return (
    <div className="flex min-h-full flex-1 flex-col items-center justify-center bg-muted/30 px-4 py-12">
      <Link href="/" className="mb-6 text-lg font-semibold">
        NLNP-PAMO
      </Link>
      <div className="w-full max-w-md">{children}</div>
    </div>
  );
}
