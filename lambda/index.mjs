// =============================================================================
// index.mjs – Lambda-Funktion FaceRecognition
// Autor:  Jesse
// Datum:  2026-12-09, überarbeitet 2026-12-16 (Vereinfachung mit KI-Unterstützung, siehe README)
// Quellen:
//   - https://docs.aws.amazon.com/rekognition/latest/APIReference/API_RecognizeCelebrities.html
//   - https://docs.aws.amazon.com/lambda/latest/dg/with-s3-example.html
//   - https://docs.aws.amazon.com/AWSJavaScriptSDK/v3/latest/client/rekognition/
//   - https://docs.aws.amazon.com/AmazonS3/latest/userguide/notification-content-structure.html
//
// Ablauf: Ein Upload im In-Bucket startet diese Funktion. Sie lässt das Bild
// von Amazon Rekognition auswerten (RecognizeCelebrities), speichert die
// komplette Antwort als JSON im Out-Bucket und schreibt Name und
// MatchConfidence jeder erkannten Person ins Log (CloudWatch).
//
// Das AWS SDK v3 ist in der Node.js-Runtime von Lambda schon enthalten,
// deshalb braucht es weder npm install noch eine package.json.
//
// WICHTIG: Es wird NUR in den Out-Bucket geschrieben, nie in den In-Bucket.
// Sonst würde jedes Ergebnis die Funktion wieder starten (Endlosschleife).
// =============================================================================

import {
  RekognitionClient,
  RecognizeCelebritiesCommand,
} from "@aws-sdk/client-rekognition";
import { S3Client, PutObjectCommand } from "@aws-sdk/client-s3";

// Die Clients werden einmal ausserhalb des Handlers erstellt, so werden sie
// bei mehreren Aufrufen wiederverwendet. Region und Zugangsdaten kommen
// automatisch von Lambda (über die LabRole).
const rekognition = new RekognitionClient({});
const s3 = new S3Client({});

// Name des Out-Buckets. init.sh setzt ihn als Umgebungsvariable.
const OUT_BUCKET = process.env.OUT_BUCKET;

// Speichert Daten als JSON-Datei im Out-Bucket.
// key = Dateiname, data = Inhalt (wird in Text umgewandelt).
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

// Der Handler wird von Lambda bei jedem Upload aufgerufen.
// "event" enthält die Infos von S3 (welcher Bucket, welche Datei).
export const handler = async (event) => {
  if (!OUT_BUCKET) {
    throw new Error("Umgebungsvariable OUT_BUCKET ist nicht gesetzt.");
  }

  // Ein Event kann mehrere Einträge (Records) haben, meistens ist es nur einer.
  for (const record of event.Records) {
    const inBucket = record.s3.bucket.name;

    // Der Dateiname im Event ist URL-codiert: Leerzeichen sind "+", Sonderzeichen
    // sind %XX. Ohne Decodieren würde Rekognition solche Dateien nicht finden.
    const key = decodeURIComponent(record.s3.object.key.replace(/\+/g, " "));

    // Sicherheitsnetz gegen die Endlosschleife (siehe Kopfkommentar).
    if (inBucket === OUT_BUCKET) {
      throw new Error("Out-Bucket und In-Bucket sind identisch - abgebrochen.");
    }

    // Name der Ergebnisdatei: Bildname inkl. Endung + ".json", z. B. foto.jpg.json
    const resultKey = `${key}.json`;
    console.log(`Verarbeite Bild: s3://${inBucket}/${key}`);

    try {
      // Rekognition liest das Bild direkt aus S3 (max. 15 MB, nur JPEG/PNG).
      const result = await rekognition.send(
        new RecognizeCelebritiesCommand({
          Image: { S3Object: { Bucket: inBucket, Name: key } },
        })
      );

      // Name und MatchConfidence jeder erkannten Person ins Log schreiben.
      if (result.CelebrityFaces.length === 0) {
        console.log("Keine bekannte Person erkannt.");
      }
      for (const face of result.CelebrityFaces) {
        console.log(
          `Erkannt: ${face.Name} (MatchConfidence: ${face.MatchConfidence.toFixed(2)} %)`
        );
      }

      // Die komplette Antwort von Rekognition als JSON im Out-Bucket speichern.
      await schreibeJson(resultKey, result);
      console.log(`Ergebnis gespeichert: s3://${OUT_BUCKET}/${resultKey}`);
    } catch (err) {
      // Bei einem Fehler (z. B. ungültiges Format, Bild zu gross) speichern wir
      // eine JSON-Datei mit dem Feld "error". So bekommt test.sh eine Antwort
      // und wartet nicht bis zum Timeout. Wir werfen den Fehler bewusst nicht
      // erneut, sonst würde Lambda die Funktion automatisch wiederholen.
      console.error(`Fehler bei ${key}: ${err.name} - ${err.message}`);
      await schreibeJson(resultKey, {
        error: err.name,
        message: err.message,
        image: key,
      });
    }
  }
};
