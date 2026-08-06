import { NextResponse } from "next/server";
import { auth } from "@/lib/auth";

const roleRoutePrefixes: Record<string, string> = {
  "/admin": "Admin",
  "/staff": "Staff",
  "/dashboard": "User",
  "/account": "User",
  "/permits": "User",
};

export default auth((req) => {
  const { pathname } = req.nextUrl;
  const requiredRole = Object.entries(roleRoutePrefixes).find(([prefix]) =>
    pathname.startsWith(prefix)
  )?.[1];

  if (!requiredRole) return NextResponse.next();

  const role = req.auth?.user?.role;
  if (!role) {
    return NextResponse.redirect(new URL("/login", req.url));
  }

  if (requiredRole === "Staff" && role !== "Staff" && role !== "Admin") {
    return NextResponse.redirect(new URL("/dashboard", req.url));
  }

  if (requiredRole === "Admin" && role !== "Admin") {
    return NextResponse.redirect(new URL("/dashboard", req.url));
  }

  return NextResponse.next();
});

export const config = {
  matcher: [
    "/admin/:path*",
    "/staff/:path*",
    "/dashboard/:path*",
    "/account/:path*",
    "/permits/:path*",
  ],
};
