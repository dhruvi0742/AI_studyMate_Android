
import { createRequire } from "module";

const require = createRequire(import.meta.url);

// pdf-parse v1.1.1 CommonJS import
const pdfParse = require("pdf-parse");

// ==========================================
// EXTRACT PDF TEXT
// ==========================================

export const extractPdfText = async (buffer) => {
  try {
    if (!buffer || buffer.length === 0) {
      throw new Error("PDF file buffer is missing.");
    }

    console.log("Starting PDF text extraction...");

    // Extract PDF text using pdf-parse v1.1.1
    const result = await pdfParse(buffer);

    const text = result?.text?.trim() || "";
    const pages = Number(result?.numpages) || 0;

    console.log("PDF text extraction completed.");
    console.log("Pages:", pages);
    console.log("Characters:", text.length);

    if (!text) {
      throw new Error(
        "No readable text found. This may be a scanned PDF."
      );
    }

    return {
      text,
      pages,
    };
  } catch (error) {
    console.error("PDF Text Extraction Error:", error.message);

    throw new Error(
      error.message || "Failed to extract text from PDF."
    );
  }
};
