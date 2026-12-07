import dotenv from "dotenv";
import type { RowDataPacket } from "mysql2";
import database from "./config/database";
import app from "./app";

const PORT = process.env.PORT ? Number(process.env.PORT) : 3000;

interface DatabaseNameRow extends RowDataPacket {
  selected_database: string;
}

const startServer = async (): Promise<void> => {
  try {
    dotenv.config();
    if (!process.env.JWT_SECRET || Buffer.byteLength(process.env.JWT_SECRET, "utf8") < 32) {
      throw new Error("JWT_SECRET must be configured with at least 32 bytes.");
    }
    const configuredDatabase = process.env.DB_NAME;
    if (!configuredDatabase) {
      throw new Error("DB_NAME must be configured.");
    }
    if (!Number.isInteger(PORT) || PORT < 1 || PORT > 65535) {
      throw new Error("PORT must be a valid TCP port.");
    }

    const connection = await database.getConnection();
    let selectedDatabase: string | undefined;
    try {
      const [rows] = await connection.query<DatabaseNameRow[]>(
        "SELECT DATABASE() AS selected_database",
      );
      selectedDatabase = rows[0]?.selected_database;
    } finally {
      connection.release();
    }
    if (selectedDatabase !== configuredDatabase) {
      throw new Error("The configured MySQL connection is not using DB_NAME.");
    }

    const server = app.listen(PORT, () => {
      console.log(`DAPKICKS API running on port ${PORT}; MySQL connected`);
    });
    server.on("error", (error) => {
      console.error("API listener failed:", error.message);
      void database.end().catch((shutdownError: unknown) => {
        console.error("Database shutdown failed:", shutdownError instanceof Error ? shutdownError.message : "unknown error");
      }).finally(() => {
        process.exitCode = 1;
      });
    });
    const shutdown = (): void => {
      server.close(() => {
        void database.end().then(() => process.exit(0)).catch((error: unknown) => {
          console.error("Database shutdown failed:", error instanceof Error ? error.message : "unknown error");
          process.exit(1);
        });
      });
    };
    process.once("SIGINT", shutdown);
    process.once("SIGTERM", shutdown);
  } catch (error) {
    await database.end();
    console.error("API startup failed:", error instanceof Error ? error.message : "unknown error");
    process.exitCode = 1;
  }
};

void startServer();
