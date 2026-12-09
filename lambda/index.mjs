// =============================================================================
// index.mjs – Lambda-Funktion FaceRecognition
// Autor:  Jesse
// Datum:  2026-12-09
// Quellen:
//   - https://docs.aws.amazon.com/rekognition/latest/APIReference/API_RecognizeCelebrities.html
//   - https://docs.aws.amazon.com/lambda/latest/dg/with-s3-example.html
//   - https://docs.aws.amazon.com/AWSJavaScriptSDK/v3/latest/client/rekognition/
//   - https://docs.aws.amazon.com/AmazonS3/latest/userguide/notification-content-structure.html
//
// Ablauf: Ein Upload im In-Bucket löst diese Funktion aus. Sie lässt das Bild
// von Amazon Rekognition auswerten (RecognizeCelebrities), speichert die
// vollständige Antwort als JSON im Out-Bucket und schreibt Name und
// MatchConfidence jeder erkannten Person ins Log (CloudWatch).
//
// Das AWS SDK v3 ist in der Node.js-Runtime von Lambda bereits enthalten,
// deshalb braucht es weder npm install noch eine package.json.
//
// WICHTIG: Es wird NUR in den Out-Bucket geschrieben, nie in den In-Bucket.
// Sonst würde jedes Ergebnis die Funktion erneut auslösen (Endlosschleife).
// =============================================================================

import {
  RekognitionClient,
  RecognizeCelebritiesCommand,
} from "@aws-sdk/client-rekognition";
import { S3Client, PutObjectCommand } from "@aws-sdk/client-s3";

// Clients einmal ausserhalb des Handlers erstellen: Bei mehreren Aufrufen
// auf derselben Instanz werden sie wiederverwendet (schneller).
// Region und Zugangsdaten kommen automatisch aus der Lambda-Umgebung (LabRole).
const rekognition = new RekognitionClient({});
const s3 = new S3Client({});

// Name des Out-Buckets; wird von init.sh als Umgebungsvariable gesetzt.
const OUT_BUCKET = process.env.OUT_BUCKET;

/**
 * Speichert ein Objekt als JSON-Datei im Out-Bucket.
 * @param {string} key  Dateiname im Out-Bucket
 * @param {object} data Inhalt, der als JSON gespeichert wird
 */
async function schreibeJson(key, data) {
  await s3.send(
    new PutObjectCommand({
      Bucket: OUT_BUCKET,
      Key: key,
      Body: JSON.stringify(data, null, 2),
      ContentType: "application/json",
    })
  );
}

export const handler = async (event) => {
  if (!OUT_BUCKET) {
    throw new Error("Umgebungsvariable OUT_BUCKET ist nicht gesetzt.");
  }

  // Ein S3-Event kann mehrere Einträge (Records) enthalten; meistens ist es einer.
  for (const record of event.Records ?? []) {
    const inBucket = record.s3.bucket.name;

    // Der Key im Event ist URL-codiert: Leerzeichen werden zu "+", Sonderzeichen
    // zu %XX. Ohne Decodieren würde Rekognition Dateien mit Leerzeichen nicht finden.
    const key = decodeURIComponent(record.s3.object.key.replace(/\+/g, " "));

    // Sicherheitsnetz gegen die Endlosschleife (siehe Kopfkommentar).
    if (inBucket === OUT_BUCKET) {
      throw new Error("Out-Bucket und In-Bucket sind identisch - abgebrochen.");
    }

    // Name der Ergebnisdatei: <Bildname inkl. Endung>.json, z. B. foto.jpg.json
    const resultKey = `${key}.json`;
    console.log(`Verarbeite Bild: s3://${inBucket}/${key}`);

    try {
      // Rekognition liest das Bild direkt aus S3 (max. 15 MB, nur JPEG/PNG).
      const result = await rekognition.send(
        new RecognizeCelebritiesCommand({
          Image: { S3Object: { Bucket: inBucket, Name: key } },
        })
      );

      // Name + MatchConfidence jeder erkannten Person ins Log schreiben.
      const faces = result.CelebrityFaces ?? [];
      if (faces.length === 0) {
        console.log("Keine bekannte Person erkannt.");
      }
      for (const face of faces) {
        console.log(
          `Erkannt: ${face.Name} (MatchConfidence: ${face.MatchConfidence.toFixed(2)} %)`
        );
      }

      // Vollständige Rekognition-Antwort als JSON im Out-Bucket ablegen.
      await schreibeJson(resultKey, result);
      console.log(`Ergebnis gespeichert: s3://${OUT_BUCKET}/${resultKey}`);
    } catch (err) {
      // Fehler (z. B. ungültiges Format, Bild zu gross) werden geloggt und als
      // JSON mit dem Feld "error" im Out-Bucket abgelegt. So bekommt test.sh
      // eine Antwort, statt bis zum Timeout zu warten. Es wird bewusst nicht
      // erneut geworfen, damit Lambda die Funktion nicht automatisch wiederholt.
      console.error(`Fehler bei ${key}: ${err.name} - ${err.message}`);
      await schreibeJson(resultKey, {
        error: err.name,
        message: err.message,
        image: key,
      });
    }
  }
};
