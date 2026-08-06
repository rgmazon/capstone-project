import { NavHeader } from "@/components/nav-header";

const links = [{ href: "/staff/permits", label: "Permits" }];

export default function StaffLayout({
  children,
}: Readonly<{ children: React.ReactNode }>) {
  return (
    <div className="flex min-h-full flex-col">
      <NavHeader links={links} />
      <div className="flex-1">{children}</div>
    </div>
  );
}
