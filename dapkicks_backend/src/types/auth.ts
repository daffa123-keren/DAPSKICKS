export type UserRole = "admin" | "customer";

export interface AuthenticatedUser {
  id: number;
  name: string;
  email: string;
  role: UserRole;
}
