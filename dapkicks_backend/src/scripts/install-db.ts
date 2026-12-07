import { readFile } from "node:fs/promises";
import { resolve } from "node:path";
import dotenv from "dotenv";
import database from "../config/database";

dotenv.config();

const installDatabase = async (): Promise<void> => {
  const configuredName = process.env.DB_NAME;
  if (!configuredName) {
    throw new Error("DB_NAME must be configured before installing the schema.");
  }

  const schema = await readFile(resolve(process.cwd(), "database", "schema.sql"), "utf8");
  const connection = await database.getConnection();
  try {
    for (const statement of schema.split(";").map((part) => part.trim()).filter(Boolean)) {
      await connection.query(statement);
    }
    console.log(`DAPKICKS schema installed in ${configuredName}. Existing tables and rows were not dropped.`);
  } finally {
    connection.release();
    await database.end();
  }
};

installDatabase().catch((error: unknown) => {
  console.error("Database installation failed:", error instanceof Error ? error.message : "unknown error");
  process.exitCode = 1;
});
