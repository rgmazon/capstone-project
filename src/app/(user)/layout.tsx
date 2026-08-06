import { NavHeader } from "@/components/nav-header";

const links = [
  { href: "/dashboard", label: "Dashboard" },
  { href: "/permits", label: "Permits" },
  { href: "/bms", label: "Sightings" },
  { href: "/account", label: "Account" },
];

export default function UserLayout({
  children,
}: Readonly<{ children: React.ReactNode }>) {
  return (
    <div className="flex min-h-full flex-col">
      <NavHeader links={links} />
      <div className="flex-1">{children}</div>
    </div>
  );
}
