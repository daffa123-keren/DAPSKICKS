import bcrypt from "bcryptjs";
import { createInterface } from "node:readline/promises";
import { stdin, stdout } from "node:process";
import type { ResultSetHeader, RowDataPacket } from "mysql2";
import dotenv from "dotenv";
import database from "../config/database";
import type { UserRole } from "../types/auth";

dotenv.config();

const readHidden = (prompt: string): Promise<string> => {
  if (!stdin.isTTY || !stdout.isTTY) {
    return Promise.reject(new Error("Run this command from an interactive terminal so the password stays private."));
  }

  stdout.write(prompt);
  stdin.setRawMode(true);
  stdin.resume();
  return new Promise((resolve, reject) => {
    let value = "";
    const cleanup = (): void => {
      stdin.off("data", onData);
      stdin.setRawMode(false);
      stdout.write("\n");
    };
    const onData = (chunk: Buffer): void => {
      for (const character of chunk.toString("utf8")) {
        if (character === "\u0003") {
          cleanup();
          reject(new Error("Input cancelled."));
          return;
        }
        if (character === "\r" || character === "\n") {
          cleanup();
          resolve(value);
          return;
        }
        if (character === "\u007f" || character === "\b") {
          value = value.slice(0, -1);
          continue;
        }
        if (character >= " ") {
          value += character;
        }
      }
    };
    stdin.on("data", onData);
  });
};

const seedUser = async (): Promise<void> => {
  const role = process.argv[2];
  if (role !== "admin" && role !== "customer") {
    throw new Error("Specify the account role: admin or customer.");
  }

  const prompt = createInterface({ input: stdin, output: stdout });
  let name: string;
  let email: string;
  try {
    name = (await prompt.question("Name: ")).trim();
    email = (await prompt.question("Email: ")).trim().toLowerCase();
  } finally {
    prompt.close();
  }

  if (name.length < 2 || name.length > 100 || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email) || email.length > 254) {
    throw new Error("Name or email is invalid.");
  }

  const [existingRows] = await database.execute<RowDataPacket[]>(
    "SELECT id, role FROM users WHERE email = ? LIMIT 1",
    [email],
  );
  if (existingRows[0]) {
    if (existingRows[0].role === role) {
      console.log(`A ${role} account with this email already exists; no changes were made.`);
      return;
    }
    throw new Error("This email is already registered with a different role; no changes were made.");
  }

  const password = await readHidden("Password (minimum 12 characters): ");
  const confirmation = await readHidden("Confirm password: ");
  if (password.length < 12 || Buffer.byteLength(password, "utf8") > 72 || password !== confirmation) {
    throw new Error("Password must match the confirmation and contain 12 to 72 bytes.");
  }

  const hash = await bcrypt.hash(password, 12);
  const [result] = await database.execute<ResultSetHeader>(
    "INSERT INTO users (name, email, password, role) VALUES (?, ?, ?, ?)",
    [name, email, hash, role as UserRole],
  );
  console.log(`${role} account created with user ID ${result.insertId}. The password was not displayed.`);
};

seedUser()
  .catch((error: unknown) => {
    console.error("User seeding failed:", error instanceof Error ? error.message : "unknown error");
    process.exitCode = 1;
  })
  .finally(async () => {
    await database.end();
  });
